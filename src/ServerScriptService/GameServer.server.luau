local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local DataStoreService = game:GetService("DataStoreService")
local MarketplaceService = game:GetService("MarketplaceService")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("IceCreamShared")
local Config = require(Shared:WaitForChild("GameConfig"))
local BigNumber = require(Shared:WaitForChild("BigNumber"))
local Remotes = Shared:WaitForChild("Remotes")

local StateUpdate   = Remotes:WaitForChild("StateUpdate")
local ActionRequest = Remotes:WaitForChild("ActionRequest")
local OpenUI        = Remotes:WaitForChild("OpenUI")
local Notify        = Remotes:WaitForChild("Notify")
local VFXEvent      = Remotes:WaitForChild("VFXEvent")

local NPCBuilder  = require(script.Parent:WaitForChild("NPCBuilder"))
local ConeBuilder = require(script.Parent:WaitForChild("ConeBuilder"))

local World = workspace:WaitForChild("IceCreamWorld")
local PlotsFolder = World:WaitForChild("Plots")
local GlobalLB = World:WaitForChild("Landmarks"):WaitForChild("GlobalLeaderboards")
local NPCContainer = World:WaitForChild("GlobalNPCs")
local Templates = ServerStorage:WaitForChild("TycoonTemplates")

local saveStore, cashODS, soldODS
if (not RunService:IsStudio()) or Config.USE_DATASTORE_IN_STUDIO then
	pcall(function() saveStore = DataStoreService:GetDataStore("IceCreamFactory_v1") end)
	pcall(function() cashODS   = DataStoreService:GetOrderedDataStore("IceCreamCash_v1") end)
	pcall(function() soldODS   = DataStoreService:GetOrderedDataStore("IceCreamSold_v1") end)
end

local IS_STUDIO = RunService:IsStudio()
local PlayerSessions = {}
local PlotOwners = {}

local function defaultWingState(idx)
	return {
		unlocked = (idx == 1),
		claimed = false,
		baseCount = 5,
		maxBase = 5,
		outputCones = {},
		workers = 0,
		hasRestocker = false,
		hasManager = false,
		hasAutoSell = false,
		upgrades = { value = 1, stockLimit = 1, workerSpeed = 1, restockerSpeed = 1 },
	}
end

local function defaultSaveData()
	local wings = {}
	for i = 1, 7 do wings[i] = defaultWingState(i) end
	return {
		cash = 0,
		lifetimeCash = 0,
		sold = 0,
		investors = 0,
		rebirths = 0,
		customerSpeedLevel = 1,
		discovered = { vanilla = false },
		claimedIndex = {},
		passes = {},
		potions = { cashBoost = 0, customerSpeedBoost = 0 },
		starterBought = false,
		wings = wings,
	}
end

local function getPlotModel(idx)
	return PlotsFolder:FindFirstChild("Plot_" .. idx)
end

local function getWingModel(plot, idx)
	if not plot then return nil end
	if idx == 1 then return plot:FindFirstChild("StarterStation") end
	local ew = plot:FindFirstChild("ExpandedWings")
	return ew and ew:FindFirstChild("Wing_" .. idx)
end

local function getGlobalCashMult(data)
	local m = Config.GetInvestorMultiplier(data.investors, data.passes.rebirth_master)
	if data.passes.vip then m = m * 3 end
	if data.passes.icecream_master then m = m * 2 end
	if (data.potions.cashBoost or 0) > 0 then m = m * 2 end
	return m
end

local function getWingConeValue(data, wingIdx, mutation)
	local w = data.wings[wingIdx]
	local base = Config.GetWingUnitValue(wingIdx, w.upgrades.value)
	local mutMult = (Config.MUTATIONS[mutation] and Config.MUTATIONS[mutation].mult) or 1
	return math.max(1, math.floor(base * mutMult * getGlobalCashMult(data) + 0.5))
end

local function estimateProfitPerSecond(data)
	local total = 0
	for i = 1, 7 do
		local w = data.wings[i]
		if w and w.unlocked and w.claimed then
			local wc = math.max(0.4, w.workers)
			local spd = Config.GetWingSpeed(w.upgrades.workerSpeed) * (w.hasManager and 2 or 1) * (w.hasRestocker and 1.35 or 1)
			total = total + getWingConeValue(data, i, "normal") * wc * spd * 0.42
		end
	end
	return math.max(10 * getGlobalCashMult(data), total)
end

local function rollMutation(data)
	local r = math.random()
	local rC = Config.MUTATIONS.rainbow.chance
	local gC = Config.MUTATIONS.golden.chance * (data.passes.icecream_master and 2 or 1)
	if r < rC then return "rainbow" end
	if r < rC + gC then return "golden" end
	return "normal"
end

local function setPadState(padModel, visible)
	if not padModel then return end
	padModel:SetAttribute("Active", visible)
	for _, d in ipairs(padModel:GetDescendants()) do
		if d:IsA("BasePart") then
			d.Transparency = visible and 0 or 1
			d.CanCollide = false
		elseif d:IsA("BillboardGui") or d:IsA("ProximityPrompt") then
			d.Enabled = visible
		end
	end
end

local function updatePlayerCarryVisual(player, sess)
	local char = player.Character
	if not char then return end
	local old = char:FindFirstChild("CarriedIceCreams")
	if old then old:Destroy() end
	local list = sess.carrying
	if not list or #list == 0 then return end
	local ut = char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso")
	if not ut then return end

	local holder = Instance.new("Model"); holder.Name = "CarriedIceCreams"
	for i = 1, math.min(6, #list) do
		local item = list[i]
		local fl = Config.GetFlavor(item.wingIdx)
		local cm = ConeBuilder.MakeCone(holder, Vector3.zero, fl, item.mut, 0.72)
		for _, p in ipairs(cm:GetDescendants()) do
			if p:IsA("BasePart") then p.Anchored = false; p.CanCollide = false; p.Massless = true end
		end
		cm:PivotTo(ut.CFrame * CFrame.new(0, 0.25 + (i - 1) * 0.85, -1.35))
		for _, p in ipairs(cm:GetDescendants()) do
			if p:IsA("BasePart") then
				local w = Instance.new("WeldConstraint"); w.Part0 = ut; w.Part1 = p; w.Parent = p
			end
		end
	end
	holder.Parent = char
end

local function updateVIPTag(player, hasVIP)
	local char = player.Character
	local head = char and char:FindFirstChild("Head")
	if not head then return end
	local old = head:FindFirstChild("VIPTag"); if old then old:Destroy() end
	if not hasVIP then return end
	local bb = Instance.new("BillboardGui"); bb.Name = "VIPTag"; bb.Size = UDim2.new(0,120,0,50); bb.StudsOffset = Vector3.new(0,2.4,0); bb.Parent = head
	local l = Instance.new("TextLabel"); l.Size = UDim2.fromScale(1,1); l.BackgroundTransparency = 1; l.Text = "VIP"; l.Font = Enum.Font.FredokaOne; l.TextScaled = true; l.TextColor3 = Color3.fromRGB(255,220,58); l.Parent = bb; Instance.new("UIStroke", l).Thickness = 2.5
end

local function rebuildOutputVisual(wingModel, wingIdx, outputCones)
	local conv = wingModel and wingModel:FindFirstChild("Conveyor")
	local tray = conv and conv:FindFirstChild("OutputTray")
	local sf = conv and conv:FindFirstChild("OutputCones")
	if not tray or not sf then return end
	sf:ClearAllChildren()
	local fl = Config.GetFlavor(wingIdx)
	for i = 1, math.min(14, #outputCones) do
		local c = outputCones[i]
		local col = (i - 1) % 2
		local row = math.floor((i - 1) / 2)
		ConeBuilder.MakeCone(sf, tray.Position + Vector3.new((col - 0.5) * 0.9, 1.9 + row * 0.95, 0), fl, c.mut, 0.72)
	end
end

local function rebuildCounterVisual(plot, counterCones)
	local sc = plot and plot:FindFirstChild("SaleCounter")
	local top = sc and sc:FindFirstChild("TableTop")
	local sf = sc and sc:FindFirstChild("StackedCones")
	if not top or not sf then return end
	sf:ClearAllChildren()
	for i = 1, math.min(18, #counterCones) do
		local c = counterCones[i]
		local fl = Config.GetFlavor(c.wingIdx)
		local idx0 = i - 1
		local lane = (idx0 % 3) - 1
		local tier = math.floor(idx0 / 3)
		local wp = (top.CFrame * CFrame.new(lane * 2.2, 0.42 + tier * 1.0, 0)).Position
		ConeBuilder.MakeCone(sf, wp, fl, c.mut, 0.85)
	end
end

local function refreshPlotUI(sess)
	local plot = sess.plot
	local data = sess.data
	if not plot then return end

	local wh = plot:FindFirstChild("StarterWarehouse")
	local ownSign = wh and wh:FindFirstChild("OwnerSign")
	if ownSign then
		local lbl = ownSign:FindFirstChildWhichIsA("TextLabel", true)
		if lbl then lbl.Text = sess.player.DisplayName .. "'s Factory" end
	end

	local csBoard = plot:FindFirstChild("CustomerSpeedBoard")
	local csBody = csBoard and csBoard:FindFirstChild("BoardBody")
	local csf = csBody and csBody:FindFirstChild("BoardGui") and csBody.BoardGui:FindFirstChild("Frame")
	if csf then
		local lvl = data.customerSpeedLevel
		local curS = Config.GetCustomerSpeed(lvl)
		local isMax = lvl >= Config.CUSTOMER_SPEED.maxLevel
		csf.RateLabel.Text = isMax and string.format("%.1fx (MAX)", curS) or string.format("%.1fx -> %.1fx", curS, Config.GetCustomerSpeed(lvl + 1))
		csf.BuyButton.Text = isMax and "MAX" or BigNumber.Money(Config.GetCustomerSpeedCost(lvl))
	end

	local cb = plot.SaleCounter.TableTop:FindFirstChild("CounterStatus")
	if cb then
		local tot = 0
		for _, item in ipairs(sess.counterCones) do tot = tot + item.val end
		cb.ValueLabel.Text = BigNumber.Money(tot)
		cb.CountLabel.Text = string.format("%d / %d", #sess.counterCones, sess.counterLimit)
	end

	for i = 1, 7 do
		local w = data.wings[i]
		local wm = getWingModel(plot, i)
		if wm then
			local conv = wm:FindFirstChild("Conveyor")
			if conv then
				local bowl = conv:FindFirstChild("MixingBowl")
				local bg = bowl and bowl:FindFirstChild("BowlGui")
				if bg then bg.Count.Text = string.format("%d / %d", w.baseCount, w.maxBase) end
				local ppBowl = bowl and bowl:FindFirstChild("MixPrompt")
				if ppBowl then ppBowl.Enabled = w.unlocked and w.claimed and (w.baseCount < w.maxBase) end
				local ppBelt = conv.Belt and conv.Belt:FindFirstChild("CraftPrompt")
				if ppBelt then ppBelt.Enabled = w.unlocked and w.claimed and (w.baseCount > 0) end

				local tray = conv:FindFirstChild("OutputTray")
				local og = tray and tray:FindFirstChild("OutputGui")
				local lim = Config.GetWingStockLimit(w.upgrades.stockLimit)
				if og then
					local sum = 0
					for _, c in ipairs(w.outputCones) do sum = sum + c.val end
					og.ValueLabel.Text = BigNumber.Money(sum)
					og.CountLabel.Text = string.format("%d/%d", #w.outputCones, lim)
					og.AutoBadge.Visible = w.hasAutoSell
				end
				local ppOut = tray and tray:FindFirstChild("PickupPrompt")
				if ppOut then ppOut.Enabled = w.unlocked and w.claimed and (#w.outputCones > 0) end
			end

			local board = wm:FindFirstChild("UpgradeBoard")
			local bf = board and board:FindFirstChild("BoardFace")
			local root = bf and bf:FindFirstChild("BoardGui") and bf.BoardGui:FindFirstChild("Frame")
			if root and root:FindFirstChild("Card_value") then
				local cv = root.Card_value
				local curV = getWingConeValue(data, i, "normal")
				local nxtV = math.max(1, math.floor(Config.GetWingUnitValue(i, w.upgrades.value + 1) * getGlobalCashMult(data) + 0.5))
				local isMax = w.upgrades.value >= Config.WING_UPGRADES.value.maxLevel
				cv.StatLabel.Text = isMax and (BigNumber.Money(curV).." (MAX)") or (BigNumber.Money(curV).." -> "..BigNumber.Money(nxtV))
				cv.BuyButton.Text = isMax and "MAX" or BigNumber.Money(Config.GetWingUpgradeCost(i, "value", w.upgrades.value))
				local cs = root.Card_stockLimit
				local curL, nxtL = Config.GetWingStockLimit(w.upgrades.stockLimit), Config.GetWingStockLimit(w.upgrades.stockLimit + 1)
				cs.StatLabel.Text = (w.upgrades.stockLimit >= 11) and (curL.." (MAX)") or (curL.." -> "..nxtL)
				cs.BuyButton.Text = (w.upgrades.stockLimit >= 11) and "MAX" or BigNumber.Money(Config.GetWingUpgradeCost(i, "stockLimit", w.upgrades.stockLimit))
				local cw = root.Card_workerSpeed
				local cws = Config.GetWingSpeed(w.upgrades.workerSpeed)
				cw.StatLabel.Text = (w.upgrades.workerSpeed >= 9) and string.format("%.1fx (MAX)", cws) or string.format("%.1fx -> %.1fx", cws, Config.GetWingSpeed(w.upgrades.workerSpeed + 1))
				cw.BuyButton.Text = (w.upgrades.workerSpeed >= 9) and "MAX" or BigNumber.Money(Config.GetWingUpgradeCost(i, "workerSpeed", w.upgrades.workerSpeed))
				local cr = root.Card_restockerSpeed
				local crs = Config.GetWingSpeed(w.upgrades.restockerSpeed)
				cr.StatLabel.Text = (w.upgrades.restockerSpeed >= 9) and string.format("%.1fx (MAX)", crs) or string.format("%.1fx -> %.1fx", crs, Config.GetWingSpeed(w.upgrades.restockerSpeed + 1))
				cr.BuyButton.Text = (w.upgrades.restockerSpeed >= 9) and "MAX" or BigNumber.Money(Config.GetWingUpgradeCost(i, "restockerSpeed", w.upgrades.restockerSpeed))
			end

			local pads = wm:FindFirstChild("Pads")
			if pads then
				if i == 1 then
					setPadState(pads:FindFirstChild("Pad_ClaimConveyor"), not w.claimed)
					for wk = 1, 4 do setPadState(pads:FindFirstChild("Pad_Worker_"..wk), w.claimed and (w.workers == wk - 1)) end
					setPadState(pads:FindFirstChild("Pad_Restocker"), w.claimed and w.workers >= 1 and not w.hasRestocker)
					setPadState(pads:FindFirstChild("Pad_AutoSell"),  w.claimed and w.workers >= 1 and not w.hasAutoSell)
					setPadState(pads:FindFirstChild("Pad_Manager"),   w.claimed and w.workers >= 1 and not w.hasManager)
				else
					for wk = 1, 4 do setPadState(pads:FindFirstChild("Pad_Worker_"..wk), w.unlocked and (w.workers == wk - 1)) end
					setPadState(pads:FindFirstChild("Pad_Restocker"), w.unlocked and not w.hasRestocker)
					setPadState(pads:FindFirstChild("Pad_AutoSell"),  w.unlocked and not w.hasAutoSell)
					setPadState(pads:FindFirstChild("Pad_Manager"),   w.unlocked and not w.hasManager)
				end
			end
		end
	end
end

local function pushClientState(sess)
	local data = sess.data
	local p = sess.plot
	local guideTarget, guideText = nil, ""
	if p then
		local st = p:FindFirstChild("StarterStation")
		local w1 = data.wings[1]
		if st and not w1.claimed then
			guideText = "Claim your FREE Conveyor ($0)!"
			guideTarget = st.Pads.Pad_ClaimConveyor.PadTop.Position
		elseif #sess.carrying > 0 then
			guideText = "Place Ice Cream on your Roadside Stand!"
			guideTarget = p.SaleCounter.TableTop.Position
		elseif st and #w1.outputCones > 0 and w1.workers == 0 then
			guideText = "Pick up finished Ice Cream!"
			guideTarget = st.Conveyor.OutputTray.Position
		elseif st and w1.baseCount == 0 and not w1.hasRestocker then
			guideText = "Refill Ice Cream Base!"
			guideTarget = st.Conveyor.MixingBowl.Position
		elseif st and w1.workers == 0 and data.cash < 5 then
			guideText = "Craft an Ice Cream on the Table!"
			guideTarget = st.Conveyor.Belt.Position
		elseif st and w1.workers == 0 and data.cash >= 5 then
			guideText = "Hire your first Scooper Worker ($5)!"
			guideTarget = st.Pads.Pad_Worker_1.PadTop.Position
		end
	end

	StateUpdate:FireClient(sess.player, {
		cash = data.cash,
		lifetimeCash = data.lifetimeCash,
		sold = data.sold,
		investors = data.investors,
		pendingInvestors = Config.CalcPendingInvestors(data.lifetimeCash, data.investors, data.passes.rebirth_master),
		profitPerSec = estimateProfitPerSecond(data),
		discovered = data.discovered,
		claimedIndex = data.claimedIndex,
		passes = data.passes,
		potions = data.potions,
		starterBought = data.starterBought,
		carryingCount = #sess.carrying,
		guideText = guideText,
		guideTarget = guideTarget,
		plotIndex = sess.plotIndex,
	})
end

local function emitCashPopup(pos, amount, label)
	VFXEvent:FireAllClients("CashPopup", { pos = pos, amount = amount, label = label })
end

local function produceCone(sess, wingIdx, showBar)
	local data = sess.data
	local w = data.wings[wingIdx]
	local wm = getWingModel(sess.plot, wingIdx)
	if not w or not wm then return end
	if #w.outputCones >= Config.GetWingStockLimit(w.upgrades.stockLimit) or w.baseCount <= 0 then return end

	if showBar then
		local sp = wm.Conveyor:FindFirstChild("Station_4")
		local pbb = sp and sp:FindFirstChild("Prog_4")
		local fill = pbb and pbb:FindFirstChild("Frame") and pbb.Frame:FindFirstChild("Fill")
		if pbb and fill then
			pbb.Enabled = true
			local dur = math.max(0.35, 1.3 / (Config.GetWingSpeed(w.upgrades.workerSpeed) * (w.hasManager and 2 or 1)))
			local t0 = os.clock()
			while os.clock() - t0 < dur do
				fill.Size = UDim2.fromScale(math.clamp((os.clock() - t0) / dur, 0, 1), 1)
				task.wait(0.05)
			end
			pbb.Enabled = false
		end
	end

	if w.baseCount <= 0 then return end
	w.baseCount = w.baseCount - 1
	local mut = rollMutation(data)
	local val = getWingConeValue(data, wingIdx, mut)
	local fl = Config.GetFlavor(wingIdx)
	if not data.discovered[fl.id] then
		data.discovered[fl.id] = true
		Notify:FireClient(sess.player, "New Flavor Discovered: " .. fl.name .. "!", "gold")
	end

	if w.hasAutoSell then
		data.cash = data.cash + val; data.lifetimeCash = data.lifetimeCash + val; data.sold = data.sold + 1
		local tray = wm.Conveyor:FindFirstChild("OutputTray")
		if tray then emitCashPopup(tray.Position + Vector3.new(0, 3.2, 0), val, (mut ~= "normal") and (string.upper(mut).."! ") or "") end
	else
		table.insert(w.outputCones, { wingIdx = wingIdx, mut = mut, val = val })
		rebuildOutputVisual(wm, wingIdx, w.outputCones)
	end
	refreshPlotUI(sess); pushClientState(sess)
end

local function spawnWingStaff(sess, wingIdx)
	local wm = getWingModel(sess.plot, wingIdx)
	local npcFolder = wm and wm:FindFirstChild("NPCs")
	local conv = wm and wm:FindFirstChild("Conveyor")
	if not wm or not npcFolder or not conv then return end
	local w = sess.data.wings[wingIdx]
	local fl = Config.GetFlavor(wingIdx)

	for wk = 1, w.workers do
		local name = "Worker_" .. wk
		if not npcFolder:FindFirstChild(name) then
			local stn = conv:FindFirstChild("Station_" .. wk)
			if stn then
				local spawnPos = (stn.CFrame * CFrame.new(0, 2.8, 4.4)).Position
				task.spawn(function()
					local rig, tracks = NPCBuilder.Create("worker", name, spawnPos, stn.Position, npcFolder, fl.accentColor)
					if not rig then return end
					local hum = rig:FindFirstChildOfClass("Humanoid")
					while rig.Parent and hum and sess.player.Parent and sess.data.wings[wingIdx].unlocked do
						local spd = Config.GetWingSpeed(sess.data.wings[wingIdx].upgrades.workerSpeed) * (sess.data.wings[wingIdx].hasManager and 2 or 1)
						hum.WalkSpeed = math.clamp(9 * spd, 8, 22)
						local curStn = conv:FindFirstChild("Station_" .. wk)
						if curStn then
							hum:MoveTo((curStn.CFrame * CFrame.new(0, 0, 4.2)).Position)
							hum.MoveToFinished:Wait()
							local hrp = rig:FindFirstChild("HumanoidRootPart")
							if hrp then hrp.CFrame = CFrame.lookAt(hrp.Position, Vector3.new(curStn.Position.X, hrp.Position.Y, curStn.Position.Z)) end
							if tracks and tracks.work then tracks.work:Play(0.15) end
							task.wait(math.max(0.45, 1.8 / spd))
							if tracks and tracks.work then tracks.work:Stop(0.12) end
							if sess.data.wings[wingIdx].baseCount > 0 then produceCone(sess, wingIdx, false) end
						end
						task.wait(0.15)
					end
				end)
			end
		end
	end

	if w.hasRestocker and not npcFolder:FindFirstChild("Restocker") then
		local tub = wm:FindFirstChild("SupplyTub")
		local bowl = conv:FindFirstChild("MixingBowl")
		if tub and bowl then
			task.spawn(function()
				local rig = NPCBuilder.Create("restocker", "Restocker", tub.Position + Vector3.new(0, 2.8, 0), bowl.Position, npcFolder, fl.accentColor)
				if not rig then return end
				local hum = rig:FindFirstChildOfClass("Humanoid")
				while rig.Parent and hum and sess.player.Parent and sess.data.wings[wingIdx].hasRestocker do
					local spd = Config.GetWingSpeed(sess.data.wings[wingIdx].upgrades.restockerSpeed)
					hum.WalkSpeed = math.clamp(10 * spd, 9, 26)
					hum:MoveTo(tub.Position + Vector3.new(2, 0, 0))
					hum.MoveToFinished:Wait()
					NPCBuilder.AttachTub(rig, fl.scoopColor)
					task.wait(math.max(0.2, 0.5 / spd))
					hum:MoveTo((bowl.CFrame * CFrame.new(0, 0, 4)).Position)
					hum.MoveToFinished:Wait()
					NPCBuilder.RemoveTub(rig)
					sess.data.wings[wingIdx].baseCount = sess.data.wings[wingIdx].maxBase
					refreshPlotUI(sess)
					task.wait(math.max(0.25, 0.7 / spd))
				end
			end)
		end
	end

	if w.hasManager and not npcFolder:FindFirstChild("Manager") then
		local mp = wm.Pads:FindFirstChild("Pad_Manager")
		if mp then
			task.spawn(function() NPCBuilder.Create("manager", "Manager", mp.PadTop.Position + Vector3.new(0, 2.8, 0), conv.Belt.Position, npcFolder, fl.accentColor) end)
		end
	end
end

local function wireWingModel(sess, wm, wingIdx)
	local conv = wm:FindFirstChild("Conveyor")
	if conv then
		local ppBowl = conv.MixingBowl:FindFirstChild("MixPrompt")
		if ppBowl then
			ppBowl.Triggered:Connect(function(pl)
				if pl ~= sess.player then return end
				sess.data.wings[wingIdx].baseCount = sess.data.wings[wingIdx].maxBase
				VFXEvent:FireClient(pl, "SFX", { name = "click" })
				refreshPlotUI(sess); pushClientState(sess)
			end)
		end
		local ppBelt = conv.Belt:FindFirstChild("CraftPrompt")
		if ppBelt then
			ppBelt.Triggered:Connect(function(pl)
				if pl ~= sess.player or sess.crafting then return end
				sess.crafting = true; produceCone(sess, wingIdx, true); sess.crafting = false
			end)
		end
		local ppOut = conv.OutputTray:FindFirstChild("PickupPrompt")
		if ppOut then
			ppOut.Triggered:Connect(function(pl)
				if pl ~= sess.player then return end
				local w = sess.data.wings[wingIdx]; local took = 0
				while #w.outputCones > 0 and #sess.carrying < 10 do table.insert(sess.carrying, table.remove(w.outputCones)); took = took + 1 end
				if took > 0 then
					updatePlayerCarryVisual(pl, sess); rebuildOutputVisual(wm, wingIdx, w.outputCones)
					VFXEvent:FireClient(pl, "SFX", { name = "click" })
					refreshPlotUI(sess); pushClientState(sess)
				end
			end)
		end
	end

	local pads = wm:FindFirstChild("Pads")
	if pads then
		for _, pad in ipairs(pads:GetChildren()) do
			local top = pad:FindFirstChild("PadTop")
			local pp = top and top:FindFirstChild("ActionPrompt")
			if top and pp then
				local cd = 0
				local function activate(pl)
					if pl ~= sess.player or not pad:GetAttribute("Active") or os.clock() - cd < 0.7 then return end
					cd = os.clock()
					local w = sess.data.wings[wingIdx]
					local cost = pad:GetAttribute("Cost") or 0
					if pad.Name == "Pad_ClaimConveyor" then
						w.claimed = true
						VFXEvent:FireClient(pl, "SFX", { name = "sale" })
						VFXEvent:FireAllClients("Confetti", { pos = top.Position + Vector3.new(0, 2, 0) })
						Notify:FireClient(pl, "Claimed Starter Conveyor!", "gold")
					elseif pad.Name:sub(1, 11) == "Pad_Worker_" then
						if sess.data.cash < cost then Notify:FireClient(pl, "Need "..BigNumber.Money(cost).."!", "warn"); return end
						sess.data.cash = sess.data.cash - cost; w.workers = w.workers + 1; spawnWingStaff(sess, wingIdx)
						VFXEvent:FireClient(pl, "SFX", { name = "sale" })
					elseif pad.Name == "Pad_Restocker" then
						if sess.data.cash < cost then Notify:FireClient(pl, "Need "..BigNumber.Money(cost).."!", "warn"); return end
						sess.data.cash = sess.data.cash - cost; w.hasRestocker = true; spawnWingStaff(sess, wingIdx)
						VFXEvent:FireClient(pl, "SFX", { name = "sale" })
					elseif pad.Name == "Pad_Manager" then
						if sess.data.cash < cost then Notify:FireClient(pl, "Need "..BigNumber.Money(cost).."!", "warn"); return end
						sess.data.cash = sess.data.cash - cost; w.hasManager = true; spawnWingStaff(sess, wingIdx)
						VFXEvent:FireClient(pl, "SFX", { name = "sale" })
					elseif pad.Name == "Pad_AutoSell" then
						if sess.data.cash < cost then Notify:FireClient(pl, "Need "..BigNumber.Money(cost).."!", "warn"); return end
						sess.data.cash = sess.data.cash - cost; w.hasAutoSell = true
						VFXEvent:FireClient(pl, "SFX", { name = "sale" })
					end
					refreshPlotUI(sess); pushClientState(sess)
				end
				pp.Triggered:Connect(activate)
				top.Touched:Connect(function(hit)
					local pl = Players:GetPlayerFromCharacter(hit.Parent); if pl then activate(pl) end
				end)
			end
		end
	end
end

-- === DYNAMIC SINGLE-FLOOR EXPANSION FROM ServerStorage.TycoonTemplates! ===
local function spawnExpansionWing(sess, bd)
	local tplName = bd:GetAttribute("TemplateName")
	local wingIdx = bd:GetAttribute("WingIndex")
	local tpl = Templates:FindFirstChild(tplName)
	if not tpl then return end

	local plot = sess.plot
	local ew = plot:FindFirstChild("ExpandedWings") or Instance.new("Folder")
	ew.Name = "ExpandedWings"; ew.Parent = plot

	local doorZ = (wingIdx == 2) and -36 or -56
	local cloned = tpl:Clone()
	cloned.Name = "Wing_" .. wingIdx
	cloned:PivotTo(plot.Origin.CFrame * CFrame.new(50.5, 0, doorZ))
	cloned.Parent = ew

	bd:Destroy() -- destroys BoardedDoor, opening the 10x12 doorway seamlessly!
	sess.data.wings[wingIdx].unlocked = true
	sess.data.wings[wingIdx].claimed = true
	local fl = Config.GetFlavor(wingIdx)
	sess.data.discovered[fl.id] = true
	wireWingModel(sess, cloned, wingIdx)
	VFXEvent:FireAllClients("Confetti", { pos = (plot.Origin.CFrame * CFrame.new(28, 6, doorZ)).Position })
	VFXEvent:FireClient(sess.player, "SFX", { name = "sale" })
	Notify:FireClient(sess.player, "Expanded: " .. fl.name .. " Wing!", "gold")
	refreshPlotUI(sess); pushClientState(sess)
end

local function wirePlot(sess)
	local plot = sess.plot
	if not plot or plot:GetAttribute("Wired") then return end
	plot:SetAttribute("Wired", true)

	local function getOwnerSession()
		local owner = PlotOwners[plot:GetAttribute("PlotIndex")]
		return owner and PlayerSessions[owner]
	end

	-- Roadside Selling Stand (place own cones / steal rival cones!)
	local ppC = plot.SaleCounter.TableTop:FindFirstChild("CounterPrompt")
	if ppC then
		ppC.Triggered:Connect(function(visitor)
			local ownerSess = getOwnerSession()
			local visSess = PlayerSessions[visitor]
			if not ownerSess or not visSess then return end
			if visitor == ownerSess.player then
				local placed = 0
				while #visSess.carrying > 0 and #ownerSess.counterCones < ownerSess.counterLimit do
					table.insert(ownerSess.counterCones, table.remove(visSess.carrying)); placed = placed + 1
				end
				if placed > 0 then
					updatePlayerCarryVisual(visitor, visSess); rebuildCounterVisual(plot, ownerSess.counterCones)
					refreshPlotUI(ownerSess); pushClientState(visSess)
				end
			else
				if not visSess.data.passes.steal then
					Notify:FireClient(visitor, "Unlock 'STEAL ICE CREAMS' in Shop to raid!", "warn"); OpenUI:FireClient(visitor, "Shop"); return
				end
				local stolen = 0
				for _ = 1, 3 do
					if #ownerSess.counterCones > 0 and #visSess.carrying < 10 then
						table.insert(visSess.carrying, table.remove(ownerSess.counterCones)); stolen = stolen + 1
					end
				end
				if stolen > 0 then
					updatePlayerCarryVisual(visitor, visSess); rebuildCounterVisual(plot, ownerSess.counterCones)
					Notify:FireClient(visitor, "Stole "..stolen.." ice cream(s)!", "gold")
					refreshPlotUI(ownerSess); pushClientState(visSess)
				end
			end
		end)
	end

	local ppCS = plot.CustomerSpeedBoard.BoardBody:FindFirstChild("BuyPrompt")
	if ppCS then
		ppCS.Triggered:Connect(function(pl)
			local s = getOwnerSession(); if not s or pl ~= s.player then return end
			local lvl = s.data.customerSpeedLevel; if lvl >= Config.CUSTOMER_SPEED.maxLevel then return end
			local cost = Config.GetCustomerSpeedCost(lvl)
			if s.data.cash >= cost then s.data.cash = s.data.cash - cost; s.data.customerSpeedLevel = lvl + 1; refreshPlotUI(s); pushClientState(s) end
		end)
	end

	local ppReb = plot.RebirthKiosk.RebirthPad:FindFirstChildOfClass("ProximityPrompt")
	if ppReb then ppReb.Triggered:Connect(function(pl) local s = getOwnerSession(); if s and pl == s.player then OpenUI:FireClient(pl, "Rebirth") end end) end

	wireWingModel(sess, plot.StarterStation, 1)

	-- Wire ExpansionGates (BoardedDoor + ExpandPad!)
	local gates = plot:FindFirstChild("ExpansionGates")
	if gates then
		for _, bd in ipairs(gates:GetChildren()) do
			local cost = bd:GetAttribute("Cost") or 2000
			local signP = bd:FindFirstChild("ExpandSign")
			local ppExp = signP and signP:FindFirstChild("ExpandPrompt")
			local ePad = bd:FindFirstChild("ExpandPad")
			local eTop = ePad and ePad:FindFirstChild("PadTop")
			local ppPad = eTop and eTop:FindFirstChild("ActionPrompt")
			local busy = false
			local function tryExpand(pl)
				if busy or not bd.Parent then return end
				local s = getOwnerSession(); if not s or pl ~= s.player then return end
				if s.data.cash < cost then Notify:FireClient(pl, "Need "..BigNumber.Money(cost).." to expand!", "warn"); return end
				busy = true; s.data.cash = s.data.cash - cost; spawnExpansionWing(s, bd)
			end
			if ppExp then ppExp.Triggered:Connect(tryExpand) end
			if ppPad then ppPad.Triggered:Connect(tryExpand) end
			if eTop then eTop.Touched:Connect(function(h) local pl = Players:GetPlayerFromCharacter(h.Parent); if pl then tryExpand(pl) end end) end
		end
	end
end

local function runCustomerLoopForPlot(sess)
	local plot = sess.plot; if not plot then return end
	local oCF = plot.Origin.CFrame
	local cTop = plot.SaleCounter.TableTop
	task.spawn(function()
		while sess.player.Parent and sess.plot == plot do
			local spd = Config.GetCustomerSpeed(sess.data.customerSpeedLevel) * (sess.data.passes.speed_master and 2 or 1) * (((sess.data.potions.customerSpeedBoost or 0) > 0) and 2 or 1)
			task.wait(math.clamp(4.6 / math.sqrt(spd), 0.8, 4.6))
			if #sess.counterCones > 0 and #sess.activeCustomers < 5 then
				local spawnW = (oCF * CFrame.new(math.random() < 0.5 and -22 or 22, 2.8, 4)).Position
				local leaveW = (oCF * CFrame.new(math.random() < 0.5 and -24 or 24, 2.8, 4)).Position
				local frontC = (oCF * CFrame.new(math.random(-3, 3), 2.8, -1.6)).Position
				local cust = NPCBuilder.Create("customer", "Customer", spawnW, frontC, NPCContainer)
				if cust then
					table.insert(sess.activeCustomers, cust)
					task.spawn(function()
						local hum = cust:FindFirstChildOfClass("Humanoid")
						if hum then
							hum.WalkSpeed = math.clamp(10 * math.sqrt(spd), 10, 26)
							hum:MoveTo((oCF * CFrame.new(0, 2.8, 4)).Position); hum.MoveToFinished:Wait()
							hum:MoveTo(frontC); hum.MoveToFinished:Wait()
							local want = sess.data.passes.greedy_customers and 3 or 1
							local bought, earn = 0, 0
							for _ = 1, want do
								if #sess.counterCones > 0 then local c = table.remove(sess.counterCones); bought = bought + 1; earn = earn + c.val end
							end
							if bought > 0 then
								sess.data.cash = sess.data.cash + earn; sess.data.lifetimeCash = sess.data.lifetimeCash + earn; sess.data.sold = sess.data.sold + bought
								rebuildCounterVisual(plot, sess.counterCones)
								emitCashPopup(cTop.Position + Vector3.new(0, 2.8, 0), earn, (bought > 1) and ("x"..bought.." ") or "")
								VFXEvent:FireClient(sess.player, "SFX", { name = "cash" })
								hum.Jump = true; refreshPlotUI(sess); pushClientState(sess)
							end
							task.wait(0.35)
							hum:MoveTo((oCF * CFrame.new(0, 2.8, 4)).Position); hum.MoveToFinished:Wait()
							hum:MoveTo(leaveW); hum.MoveToFinished:Wait()
						end
						local idx = table.find(sess.activeCustomers, cust); if idx then table.remove(sess.activeCustomers, idx) end
						if cust.Parent then cust:Destroy() end
					end)
				end
			end
		end
	end)
end

ActionRequest.OnServerEvent:Connect(function(player, action, a1, a2)
	local sess = PlayerSessions[player]; if not sess then return end
	local data = sess.data
	if action == "buyWingUpgrade" then
		local wingIdx, upgId = tonumber(a1), tostring(a2)
		local w, cfg = data.wings[wingIdx], Config.WING_UPGRADES[upgId]
		if not w or not w.unlocked or not cfg then return end
		local lvl = w.upgrades[upgId] or 1; if lvl >= cfg.maxLevel then return end
		local cost = Config.GetWingUpgradeCost(wingIdx, upgId, lvl)
		if data.cash >= cost then data.cash = data.cash - cost; w.upgrades[upgId] = lvl + 1; VFXEvent:FireClient(player, "SFX", { name = "sale" }); refreshPlotUI(sess); pushClientState(sess) end
	elseif action == "buyCustomerSpeed" then
		local lvl = data.customerSpeedLevel; if lvl >= Config.CUSTOMER_SPEED.maxLevel then return end
		local cost = Config.GetCustomerSpeedCost(lvl)
		if data.cash >= cost then data.cash = data.cash - cost; data.customerSpeedLevel = lvl + 1; refreshPlotUI(sess); pushClientState(sess) end
	elseif action == "claimIndexReward" then
		local flId = tostring(a1)
		if data.discovered[flId] and not data.claimedIndex[flId] then
			for _, fl in ipairs(Config.FLAVORS) do
				if fl.id == flId then
					data.claimedIndex[flId] = true
					local rw = math.floor(fl.indexReward * getGlobalCashMult(data))
					data.cash = data.cash + rw; data.lifetimeCash = data.lifetimeCash + rw
					Notify:FireClient(player, "Claimed +"..BigNumber.Money(rw).."!", "gold"); pushClientState(sess); break
				end
			end
		end
	elseif action == "rebirth" then
		local pend = Config.CalcPendingInvestors(data.lifetimeCash, data.investors, data.passes.rebirth_master)
		if pend <= 0 then Notify:FireClient(player, "Earn more cash to attract Investors!", "warn"); return end
		data.investors = data.investors + pend; data.rebirths = data.rebirths + 1; data.cash = 0; data.customerSpeedLevel = 1
		for i = 1, 7 do data.wings[i] = defaultWingState(i) end
		sess.carrying = {}; sess.counterCones = {}; updatePlayerCarryVisual(player, sess); rebuildCounterVisual(sess.plot, {})
		refreshPlotUI(sess); pushClientState(sess)
	elseif action == "buyPass" then
		local id = tostring(a1)
		for _, gp in ipairs(Config.GAMEPASSES) do
			if gp.id == id and not data.passes[id] then
				if gp.passId > 0 then pcall(function() MarketplaceService:PromptGamePassPurchase(player, gp.passId) end)
				elseif IS_STUDIO and Config.ALLOW_STUDIO_TEST_PURCHASE then
					data.passes[id] = true; updateVIPTag(player, data.passes.vip)
					Notify:FireClient(player, "[Studio Test] Activated "..gp.name.."!", "gold"); refreshPlotUI(sess); pushClientState(sess)
				end
			end
		end
	elseif action == "buyPotion" then
		for _, pot in ipairs(Config.POTIONS) do
			if pot.id == tostring(a1) and IS_STUDIO and Config.ALLOW_STUDIO_TEST_PURCHASE then
				data.potions[pot.stat] = (data.potions[pot.stat] or 0) + pot.duration
				Notify:FireClient(player, "[Studio Test] "..pot.name.."!", "gold"); refreshPlotUI(sess); pushClientState(sess)
			end
		end
	elseif action == "buyBundle" then
		for _, b in ipairs(Config.CASH_BUNDLES) do
			if b.id == tostring(a1) and IS_STUDIO and Config.ALLOW_STUDIO_TEST_PURCHASE then
				local gain = math.floor(estimateProfitPerSecond(data) * b.seconds)
				data.cash = data.cash + gain; data.lifetimeCash = data.lifetimeCash + gain
				Notify:FireClient(player, "[Studio Test] +"..BigNumber.Money(gain).."!", "gold"); refreshPlotUI(sess); pushClientState(sess)
			end
		end
	elseif action == "buyStarterPack" and not data.starterBought and IS_STUDIO and Config.ALLOW_STUDIO_TEST_PURCHASE then
		data.starterBought = true; data.cash = data.cash + Config.STARTER_PACK.cash; data.lifetimeCash = data.lifetimeCash + Config.STARTER_PACK.cash
		local val = getWingConeValue(data, 1, "golden")
		for _ = 1, Config.STARTER_PACK.goldCones do table.insert(sess.counterCones, { wingIdx = 1, mut = "golden", val = val }) end
		rebuildCounterVisual(sess.plot, sess.counterCones)
		Notify:FireClient(player, "[Studio Test] Starter Pack claimed!", "gold"); refreshPlotUI(sess); pushClientState(sess)
	end
end)

local function refreshLeaderboards()
	for _, info in ipairs({{"MostCashBoard", "lifetimeCash", true}, {"MostSoldBoard", "sold", false}}) do
		local sc = GlobalLB:FindFirstChild(info[1])
		local rows = sc and sc:FindFirstChild("BoardGui") and sc.BoardGui.Frame:FindFirstChild("Rows")
		if rows then
			local list = {}
			for _, s in pairs(PlayerSessions) do table.insert(list, { name = s.player.DisplayName, val = s.data[info[2]] or 0 }) end
			table.sort(list, function(a, b) return a.val > b.val end)
			for r = 1, 10 do
				local row = rows:FindFirstChild("Row_"..r)
				if row then
					row.PlayerName.Text = list[r] and list[r].name or "---"
					row.Value.Text = list[r] and (info[3] and BigNumber.Money(list[r].val) or BigNumber.Format(list[r].val)) or "-"
				end
			end
		end
	end
end

Players.PlayerAdded:Connect(function(player)
	local pIdx; for i = 1, 6 do if not PlotOwners[i] then pIdx = i; break end end
	local plot = pIdx and getPlotModel(pIdx)
	if pIdx then PlotOwners[pIdx] = player end
	local data = defaultSaveData()
	if saveStore then
		local ok, res = pcall(function() return saveStore:GetAsync("u_"..player.UserId) end)
		if ok and type(res) == "table" then for k, v in pairs(res) do data[k] = v end end
	end
	local sess = { player = player, plotIndex = pIdx, plot = plot, data = data, carrying = {}, counterCones = {}, counterLimit = 24, activeCustomers = {}, crafting = false }
	PlayerSessions[player] = sess
	player.CharacterAdded:Connect(function(char)
		task.wait(0.35); updateVIPTag(player, data.passes.vip)
		if plot then
			local hrp = char:FindFirstChild("HumanoidRootPart")
			if hrp then hrp.CFrame = plot.Origin.CFrame * CFrame.new(0, 3.5, -14) end
		end
	end)
	if plot then wirePlot(sess); refreshPlotUI(sess); runCustomerLoopForPlot(sess) end
	task.wait(0.4); pushClientState(sess); refreshLeaderboards()
end)

Players.PlayerRemoving:Connect(function(player)
	local sess = PlayerSessions[player]
	if sess then
		if saveStore then pcall(function() saveStore:SetAsync("u_"..player.UserId, sess.data) end) end
		if sess.plotIndex then PlotOwners[sess.plotIndex] = nil end
		PlayerSessions[player] = nil
	end
end)

-- Ambient street strollers
task.spawn(function()
	task.wait(2)
	while true do
		task.wait(8)
		local side = (math.random(1,2)==1) and -18 or 18
		local dir = (math.random(1,2)==1) and 1 or -1
		local w = NPCBuilder.Create("customer", "Stroller", Vector3.new(side, 2.8, dir*160), Vector3.new(side, 2.8, -dir*160), NPCContainer)
		if w then
			task.spawn(function()
				local h = w:FindFirstChildOfClass("Humanoid")
				if h then h.WalkSpeed = math.random(8,12); h:MoveTo(Vector3.new(side, 2.8, -dir*160)); h.MoveToFinished:Wait() end
				if w.Parent then w:Destroy() end
			end)
		end
	end
end)
