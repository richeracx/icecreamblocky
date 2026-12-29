local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local CollectionService = game:GetService("CollectionService")

local player = Players.LocalPlayer
local Shared = ReplicatedStorage:WaitForChild("IceCreamShared")
local Config = require(Shared:WaitForChild("GameConfig"))
local BigNumber = require(Shared:WaitForChild("BigNumber"))
local Remotes = Shared:WaitForChild("Remotes")

local StateUpdate   = Remotes:WaitForChild("StateUpdate")
local ActionRequest = Remotes:WaitForChild("ActionRequest")
local OpenUI        = Remotes:WaitForChild("OpenUI")
local Notify        = Remotes:WaitForChild("Notify")
local VFXEvent      = Remotes:WaitForChild("VFXEvent")

-- === SAFE SFX HELPER ===
local function playSFX(key)
	local id = Config.SFX[key]
	if not id then return end
	local s = Instance.new("Sound")
	s.SoundId = id
	s.Volume = (key == "cash") and 0.42 or 0.35
	s.Parent = SoundService
	pcall(function() s:Play() end)
	task.delay(3, function() if s.Parent then s:Destroy() end end)
end

-- === BUILD SCREEN GUI ===
local gui = Instance.new("ScreenGui")
gui.Name = "IceCreamHUD"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = player:WaitForChild("PlayerGui")

local function stroke(parent, thick, col)
	local st = Instance.new("UIStroke")
	st.Thickness = thick or 3
	st.Color = col or Color3.fromRGB(24, 18, 34)
	st.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	st.Parent = parent
	return st
end

local function corner(parent, r)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r or 12)
	c.Parent = parent
	return c
end

-- Current state cache
local State = {
	cash = 0, lifetimeCash = 0, sold = 0, investors = 0, pendingInvestors = 0,
	profitPerSec = 10, discovered = {}, claimedIndex = {}, passes = {},
	potions = { cashBoost = 0, customerSpeedBoost = 0 }, starterBought = false,
	carryingCount = 0, guideText = "", guideTarget = nil, plotIndex = 1,
}

-- === 1) BOTTOM-LEFT CASH PILL ===
local cashPill = Instance.new("Frame")
cashPill.Size = UDim2.fromOffset(220, 56)
cashPill.Position = UDim2.new(0, 18, 1, -74)
cashPill.BackgroundColor3 = Color3.fromRGB(24, 20, 38)
cashPill.BackgroundTransparency = 0.25
cashPill.Parent = gui
corner(cashPill, 28); stroke(cashPill, 3, Color3.fromRGB(255, 212, 72))

local coinIco = Instance.new("TextLabel")
coinIco.Size = UDim2.fromOffset(44, 44); coinIco.Position = UDim2.fromOffset(8, 6)
coinIco.BackgroundColor3 = Color3.fromRGB(255, 210, 48); coinIco.Text = "$"
coinIco.Font = Enum.Font.FredokaOne; coinIco.TextScaled = true; coinIco.TextColor3 = Color3.fromRGB(130, 80, 10)
coinIco.Parent = cashPill; corner(coinIco, 22); stroke(coinIco, 2.5)

local cashLbl = Instance.new("TextLabel")
cashLbl.Size = UDim2.new(1, -64, 1, -6); cashLbl.Position = UDim2.fromOffset(58, 3)
cashLbl.BackgroundTransparency = 1; cashLbl.Text = "$0"
cashLbl.Font = Enum.Font.FredokaOne; cashLbl.TextScaled = true
cashLbl.TextColor3 = Color3.fromRGB(78, 255, 118)
cashLbl.TextXAlignment = Enum.TextXAlignment.Left; cashLbl.Parent = cashPill
stroke(cashLbl, 3)

-- Carry badge above cash pill
local carryPill = Instance.new("TextLabel")
carryPill.Size = UDim2.fromOffset(180, 32); carryPill.Position = UDim2.new(0, 18, 1, -114)
carryPill.BackgroundColor3 = Color3.fromRGB(236, 72, 152); carryPill.Visible = false
carryPill.Text = "Carrying: 0"; carryPill.Font = Enum.Font.FredokaOne; carryPill.TextScaled = true
carryPill.TextColor3 = Color3.new(1, 1, 1); carryPill.Parent = gui
corner(carryPill, 14); stroke(carryPill, 2.5)

-- === 2) TOP-CENTER TUTORIAL / OBJECTIVE BANNER ===
local tutBar = Instance.new("Frame")
tutBar.Size = UDim2.fromOffset(440, 48)
tutBar.Position = UDim2.new(0.5, -220, 0, 18)
tutBar.BackgroundColor3 = Color3.fromRGB(28, 22, 44); tutBar.BackgroundTransparency = 0.18
tutBar.Visible = false; tutBar.Parent = gui
corner(tutBar, 24); stroke(tutBar, 3, Color3.fromRGB(255, 220, 92))
local tutLbl = Instance.new("TextLabel")
tutLbl.Size = UDim2.new(1, -24, 1, -8); tutLbl.Position = UDim2.fromOffset(12, 4)
tutLbl.BackgroundTransparency = 1; tutLbl.Font = Enum.Font.FredokaOne; tutLbl.TextScaled = true
tutLbl.TextColor3 = Color3.fromRGB(255, 246, 178); tutLbl.Parent = tutBar
stroke(tutLbl, 2.2)

-- === 3) TOAST NOTIFICATIONS ===
local toastHolder = Instance.new("Frame")
toastHolder.Size = UDim2.fromOffset(420, 44)
toastHolder.Position = UDim2.new(0.5, -210, 0, 74)
toastHolder.BackgroundTransparency = 1; toastHolder.Parent = gui

local function showToast(msg, kind)
	local col = (kind == "gold") and Color3.fromRGB(255, 214, 62)
		or ((kind == "warn") and Color3.fromRGB(255, 92, 92) or Color3.fromRGB(168, 232, 255))
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1); t.BackgroundColor3 = Color3.fromRGB(22, 18, 36); t.BackgroundTransparency = 0.18
	t.Text = msg; t.Font = Enum.Font.FredokaOne; t.TextScaled = true; t.TextColor3 = col
	t.Parent = toastHolder; corner(t, 16); stroke(t, 2.5, col)
	t.Position = UDim2.fromOffset(0, -14)
	TweenService:Create(t, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Position = UDim2.fromOffset(0, 0) }):Play()
	task.delay(3.0, function()
		if t.Parent then
			TweenService:Create(t, TweenInfo.new(0.35), { TextTransparency = 1, BackgroundTransparency = 1 }):Play()
			task.delay(0.4, function() if t.Parent then t:Destroy() end end)
		end
	end)
end

-- === 4) LEFT ICON BUTTONS (Shop, Index, Investors) ===
local sideNav = Instance.new("Frame")
sideNav.Size = UDim2.fromOffset(82, 270)
sideNav.Position = UDim2.new(0, 16, 0.5, -135)
sideNav.BackgroundTransparency = 1; sideNav.Parent = gui
local sLay = Instance.new("UIListLayout"); sLay.Padding = UDim.new(0, 14); sLay.Parent = sideNav

local function makeSideBtn(name, icon, label, bgCol)
	local btn = Instance.new("TextButton")
	btn.Name = name; btn.Size = UDim2.fromOffset(74, 74)
	btn.BackgroundColor3 = bgCol; btn.Text = ""
	btn.Parent = sideNav; corner(btn, 18); stroke(btn, 3.5)

	local ic = Instance.new("TextLabel"); ic.Size = UDim2.new(1, 0, 0.68, 0); ic.BackgroundTransparency = 1
	ic.Text = icon; ic.TextScaled = true; ic.Parent = btn
	local lb = Instance.new("TextLabel"); lb.Size = UDim2.new(1, 0, 0.34, 0); lb.Position = UDim2.fromScale(0, 0.64)
	lb.BackgroundTransparency = 1; lb.Text = label; lb.Font = Enum.Font.FredokaOne; lb.TextScaled = true
	lb.TextColor3 = Color3.new(1, 1, 1); lb.Parent = btn; stroke(lb, 2.2)

	local dot = Instance.new("TextLabel"); dot.Name = "Dot"
	dot.Size = UDim2.fromOffset(22, 22); dot.Position = UDim2.new(1, -16, 0, -6)
	dot.BackgroundColor3 = Color3.fromRGB(238, 42, 62); dot.Text = "!"
	dot.Font = Enum.Font.FredokaOne; dot.TextScaled = true; dot.TextColor3 = Color3.new(1,1,1)
	dot.Visible = false; dot.Parent = btn; corner(dot, 11); stroke(dot, 2)
	return btn
end

local btnShop = makeSideBtn("Shop", "🛒", "Shop", Color3.fromRGB(238, 52, 92))
local btnIndex = makeSideBtn("Index", "📕", "Index", Color3.fromRGB(218, 118, 42))
local btnRebirth = makeSideBtn("Investors", "👑", "Rebirth", Color3.fromRGB(192, 62, 232))

-- === 5) RIGHT SIDE: STARTER PACK + ACTIVE POTION TIMERS ===
local rightCol = Instance.new("Frame")
rightCol.Size = UDim2.fromOffset(124, 240)
rightCol.Position = UDim2.new(1, -140, 0.5, -90)
rightCol.BackgroundTransparency = 1; rightCol.Parent = gui
local rLay = Instance.new("UIListLayout"); rLay.Padding = UDim.new(0, 12); rLay.HorizontalAlignment = Enum.HorizontalAlignment.Right; rLay.Parent = rightCol

local starterBtn = Instance.new("TextButton")
starterBtn.Size = UDim2.fromOffset(116, 92); starterBtn.BackgroundColor3 = Color3.fromRGB(255, 196, 36)
starterBtn.Text = ""; starterBtn.Parent = rightCol; corner(starterBtn, 16); stroke(starterBtn, 3.5)
local stT1 = Instance.new("TextLabel"); stT1.Size = UDim2.new(1,-8,0.28,0); stT1.Position = UDim2.fromOffset(4,4); stT1.BackgroundTransparency = 1
stT1.Text = "STARTER PACK"; stT1.Font = Enum.Font.FredokaOne; stT1.TextScaled = true; stT1.TextColor3 = Color3.new(1,1,1); stT1.Parent = starterBtn; stroke(stT1, 2.2)
local stT2 = Instance.new("TextLabel"); stT2.Size = UDim2.new(1,-8,0.4,0); stT2.Position = UDim2.fromScale(0.04, 0.3); stT2.BackgroundTransparency = 1
stT2.Text = "$2K + 10 Gold\nCones!"; stT2.Font = Enum.Font.FredokaOne; stT2.TextScaled = true; stT2.TextColor3 = Color3.fromRGB(48, 32, 62); stT2.Parent = starterBtn
local stT3 = Instance.new("TextLabel"); stT3.Size = UDim2.new(0.8,0,0.26,0); stT3.Position = UDim2.fromScale(0.1, 0.7); stT3.BackgroundColor3 = Color3.fromRGB(48, 212, 88)
stT3.Text = "R$49"; stT3.Font = Enum.Font.FredokaOne; stT3.TextScaled = true; stT3.TextColor3 = Color3.new(1,1,1); stT3.Parent = starterBtn; corner(stT3, 8); stroke(stT3, 1.8)

local cashBoostBadge = Instance.new("Frame")
cashBoostBadge.Size = UDim2.fromOffset(104, 62); cashBoostBadge.BackgroundColor3 = Color3.fromRGB(42, 198, 78)
cashBoostBadge.Visible = false; cashBoostBadge.Parent = rightCol; corner(cashBoostBadge, 14); stroke(cashBoostBadge, 3)
local cbL1 = Instance.new("TextLabel"); cbL1.Size = UDim2.new(1,0,0.5,0); cbL1.BackgroundTransparency = 1; cbL1.Text = "2X CASH"; cbL1.Font = Enum.Font.FredokaOne; cbL1.TextScaled = true; cbL1.TextColor3 = Color3.new(1,1,1); cbL1.Parent = cashBoostBadge; stroke(cbL1, 2)
local cbTime = Instance.new("TextLabel"); cbTime.Size = UDim2.new(1,0,0.5,0); cbTime.Position = UDim2.fromScale(0,0.5); cbTime.BackgroundTransparency = 1; cbTime.Text = "15:00"; cbTime.Font = Enum.Font.FredokaOne; cbTime.TextScaled = true; cbTime.TextColor3 = Color3.fromRGB(255, 250, 140); cbTime.Parent = cashBoostBadge; stroke(cbTime, 2)

local custBoostBadge = Instance.new("Frame")
custBoostBadge.Size = UDim2.fromOffset(104, 62); custBoostBadge.BackgroundColor3 = Color3.fromRGB(148, 62, 232)
custBoostBadge.Visible = false; custBoostBadge.Parent = rightCol; corner(custBoostBadge, 14); stroke(custBoostBadge, 3)
local csL1 = Instance.new("TextLabel"); csL1.Size = UDim2.new(1,0,0.5,0); csL1.BackgroundTransparency = 1; csL1.Text = "2X CUST"; csL1.Font = Enum.Font.FredokaOne; csL1.TextScaled = true; csL1.TextColor3 = Color3.new(1,1,1); csL1.Parent = custBoostBadge; stroke(csL1, 2)
local csTime = Instance.new("TextLabel"); csTime.Size = UDim2.new(1,0,0.5,0); csTime.Position = UDim2.fromScale(0,0.5); csTime.BackgroundTransparency = 1; csTime.Text = "15:00"; csTime.Font = Enum.Font.FredokaOne; csTime.TextScaled = true; csTime.TextColor3 = Color3.fromRGB(255, 250, 140); csTime.Parent = custBoostBadge; stroke(csTime, 2)

-- === MODAL HELPER ===
local modals = {}
local function makeModal(name, title, headerCol, w, h)
	local wrap = Instance.new("Frame")
	wrap.Name = name; wrap.Size = UDim2.fromOffset(w, h)
	wrap.Position = UDim2.new(0.5, -w/2, 0.5, -h/2)
	wrap.BackgroundColor3 = Color3.fromRGB(22, 26, 44)
	wrap.Visible = false; wrap.ZIndex = 10; wrap.Parent = gui
	corner(wrap, 18); stroke(wrap, 4, Color3.fromRGB(12, 12, 22))

	local hdr = Instance.new("Frame")
	hdr.Size = UDim2.new(1, 0, 0, 62); hdr.BackgroundColor3 = headerCol
	hdr.ZIndex = 11; hdr.Parent = wrap; corner(hdr, 16)
	local hl = Instance.new("TextLabel")
	hl.Size = UDim2.new(1, -80, 1, -8); hl.Position = UDim2.fromOffset(20, 4); hl.BackgroundTransparency = 1
	hl.Text = title; hl.Font = Enum.Font.FredokaOne; hl.TextScaled = true; hl.TextColor3 = Color3.new(1,1,1)
	hl.ZIndex = 12; hl.Parent = hdr; stroke(hl, 3.5)

	local close = Instance.new("TextButton")
	close.Size = UDim2.fromOffset(48, 48); close.Position = UDim2.new(1, -36, 0, -10)
	close.Rotation = 8; close.BackgroundColor3 = Color3.fromRGB(238, 42, 62)
	close.Text = "X"; close.Font = Enum.Font.FredokaOne; close.TextScaled = true; close.TextColor3 = Color3.new(1,1,1)
	close.ZIndex = 14; close.Parent = wrap; corner(close, 12); stroke(close, 3)
	close.MouseButton1Click:Connect(function() wrap.Visible = false; playSFX("click") end)

	local body = Instance.new("ScrollingFrame")
	body.Name = "Body"; body.Size = UDim2.new(1, -24, 1, -78); body.Position = UDim2.fromOffset(12, 70)
	body.BackgroundTransparency = 1; body.ScrollBarThickness = 8; body.AutomaticCanvasSize = Enum.AutomaticSize.Y
	body.CanvasSize = UDim2.new(0, 0, 0, 0); body.ZIndex = 11; body.Parent = wrap

	modals[name] = wrap
	return wrap, body
end

local function toggleModal(name)
	local target = modals[name]
	if not target then return end
	local willShow = not target.Visible
	for k, m in pairs(modals) do m.Visible = (k == name and willShow) end
	playSFX("click")
end

-- === 6) SHOP MODAL (Potions + 6 Passes + 4 Cash Bundles!) ===
local _, shopBody = makeModal("Shop", "SHOP", Color3.fromRGB(228, 38, 72), 680, 480)
local shopLay = Instance.new("UIListLayout"); shopLay.SortOrder = Enum.SortOrder.LayoutOrder; shopLay.Padding = UDim.new(0, 14); shopLay.HorizontalAlignment = Enum.HorizontalAlignment.Center; shopLay.Parent = shopBody

local function shopSection(text)
	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(1, -12, 0, 30); lbl.BackgroundTransparency = 1
	lbl.Text = "- " .. text .. " -"; lbl.Font = Enum.Font.FredokaOne; lbl.TextScaled = true
	lbl.TextColor3 = Color3.fromRGB(255, 240, 180); lbl.LayoutOrder = (text == "POTIONS" and 1 or (text == "GAME PASSES" and 3 or 5)); lbl.ZIndex = 12; lbl.Parent = shopBody
	stroke(lbl, 2)
end

-- Potions Grid
shopSection("POTIONS")
local potGrid = Instance.new("Frame"); potGrid.LayoutOrder = 2; potGrid.Size = UDim2.new(1, -16, 0, 108); potGrid.BackgroundTransparency = 1; potGrid.ZIndex = 12; potGrid.Parent = shopBody
local pgl = Instance.new("UIGridLayout"); pgl.CellSize = UDim2.new(0.24, 0, 1, 0); pgl.CellPadding = UDim2.fromOffset(8, 0); pgl.HorizontalAlignment = Enum.HorizontalAlignment.Center; pgl.Parent = potGrid
for _, pot in ipairs(Config.POTIONS) do
	local c = Instance.new("Frame"); c.BackgroundColor3 = pot.color; c.ZIndex = 12; c.Parent = potGrid
	corner(c, 12); stroke(c, 3)
	local t1 = Instance.new("TextLabel"); t1.Size = UDim2.new(1,-8,0.4,0); t1.Position = UDim2.fromOffset(4,4); t1.BackgroundTransparency = 1
	t1.Text = pot.name; t1.Font = Enum.Font.FredokaOne; t1.TextScaled = true; t1.TextColor3 = Color3.new(1,1,1); t1.ZIndex = 13; t1.Parent = c; stroke(t1, 1.8)
	local t2 = Instance.new("TextLabel"); t2.Size = UDim2.new(1,0,0.22,0); t2.Position = UDim2.fromScale(0, 0.4); t2.BackgroundTransparency = 1
	t2.Text = pot.sub; t2.Font = Enum.Font.FredokaOne; t2.TextScaled = true; t2.TextColor3 = Color3.fromRGB(255, 250, 180); t2.ZIndex = 13; t2.Parent = c
	local b = Instance.new("TextButton"); b.Size = UDim2.new(0.84,0,0.3,0); b.Position = UDim2.fromScale(0.08, 0.65)
	b.BackgroundColor3 = Color3.fromRGB(48, 214, 92); b.Text = "R$" .. pot.price; b.Font = Enum.Font.FredokaOne; b.TextScaled = true; b.TextColor3 = Color3.new(1,1,1); b.ZIndex = 13; b.Parent = c
	corner(b, 8); stroke(b, 2)
	b.MouseButton1Click:Connect(function() ActionRequest:FireServer("buyPotion", pot.id) end)
end

-- Game Passes Grid (2 rows of 3!)
shopSection("GAME PASSES")
local passGrid = Instance.new("Frame"); passGrid.LayoutOrder = 4; passGrid.Size = UDim2.new(1, -16, 0, 290); passGrid.BackgroundTransparency = 1; passGrid.ZIndex = 12; passGrid.Parent = shopBody
local gpgl = Instance.new("UIGridLayout"); gpgl.CellSize = UDim2.fromOffset(204, 138); gpgl.CellPadding = UDim2.fromOffset(10, 10); gpgl.HorizontalAlignment = Enum.HorizontalAlignment.Center; gpgl.Parent = passGrid
local passButtons = {}
for _, gp in ipairs(Config.GAMEPASSES) do
	local c = Instance.new("Frame"); c.BackgroundColor3 = gp.color; c.ZIndex = 12; c.Parent = passGrid
	corner(c, 12); stroke(c, 3)
	if gp.badge ~= "" then
		local bd = Instance.new("TextLabel"); bd.Size = UDim2.fromOffset(48, 24); bd.Position = UDim2.new(1, -44, 0, -8)
		bd.BackgroundColor3 = Color3.fromRGB(255, 224, 52); bd.Text = gp.badge; bd.Font = Enum.Font.FredokaOne; bd.TextScaled = true; bd.TextColor3 = Color3.fromRGB(48, 24, 12); bd.ZIndex = 14; bd.Parent = c
		corner(bd, 8); stroke(bd, 2)
	end
	local t1 = Instance.new("TextLabel"); t1.Size = UDim2.new(1,-10,0,28); t1.Position = UDim2.fromOffset(5,6); t1.BackgroundTransparency = 1
	t1.Text = gp.name; t1.Font = Enum.Font.FredokaOne; t1.TextScaled = true; t1.TextColor3 = Color3.new(1,1,1); t1.ZIndex = 13; t1.Parent = c; stroke(t1, 2.2)
	local ds = Instance.new("TextLabel"); ds.Size = UDim2.new(1,-12,0,48); ds.Position = UDim2.fromOffset(6,38); ds.BackgroundTransparency = 1
	ds.Text = gp.desc; ds.Font = Enum.Font.GothamBold; ds.TextScaled = true; ds.TextColor3 = Color3.fromRGB(255, 255, 255); ds.ZIndex = 13; ds.Parent = c; stroke(ds, 1.4)
	local b = Instance.new("TextButton"); b.Size = UDim2.new(0.84,0,0,36); b.Position = UDim2.new(0.08,0,1,-44)
	b.BackgroundColor3 = Color3.fromRGB(48, 214, 92); b.Text = "R$" .. gp.price; b.Font = Enum.Font.FredokaOne; b.TextScaled = true; b.TextColor3 = Color3.new(1,1,1); b.ZIndex = 13; b.Parent = c
	corner(b, 10); stroke(b, 2)
	b.MouseButton1Click:Connect(function() ActionRequest:FireServer("buyPass", gp.id) end)
	passButtons[gp.id] = b
end

-- Cash Bundles Grid (4 bundles!)
shopSection("CASH BUNDLES")
local bndlGrid = Instance.new("Frame"); bndlGrid.LayoutOrder = 6; bndlGrid.Size = UDim2.new(1, -16, 0, 224); bndlGrid.BackgroundTransparency = 1; bndlGrid.ZIndex = 12; bndlGrid.Parent = shopBody
local bgl = Instance.new("UIGridLayout"); bgl.CellSize = UDim2.fromOffset(308, 104); bgl.CellPadding = UDim2.fromOffset(10, 10); bgl.HorizontalAlignment = Enum.HorizontalAlignment.Center; bgl.Parent = bndlGrid
local bundleDescLabels = {}
for _, bnd in ipairs(Config.CASH_BUNDLES) do
	local c = Instance.new("Frame"); c.BackgroundColor3 = Color3.fromRGB(48, 206, 82); c.ZIndex = 12; c.Parent = bndlGrid
	corner(c, 12); stroke(c, 3)
	if bnd.badge ~= "" then
		local bd = Instance.new("TextLabel"); bd.Size = UDim2.fromOffset(92, 24); bd.Position = UDim2.new(1, -88, 0, -8)
		bd.BackgroundColor3 = Color3.fromRGB(238, 42, 62); bd.Text = bnd.badge; bd.Font = Enum.Font.FredokaOne; bd.TextScaled = true; bd.TextColor3 = Color3.new(1,1,1); bd.ZIndex = 14; bd.Parent = c
		corner(bd, 8); stroke(bd, 2)
	end
	local t1 = Instance.new("TextLabel"); t1.Size = UDim2.new(1,-16,0,26); t1.Position = UDim2.fromOffset(8,6); t1.BackgroundTransparency = 1
	t1.Text = bnd.name; t1.Font = Enum.Font.FredokaOne; t1.TextScaled = true; t1.TextColor3 = Color3.fromRGB(255, 250, 148); t1.ZIndex = 13; t1.Parent = c; stroke(t1, 2)
	local d = Instance.new("TextLabel"); d.Size = UDim2.new(0.55,0,0,58); d.Position = UDim2.fromOffset(8,36); d.BackgroundTransparency = 1
	d.Text = bnd.desc; d.Font = Enum.Font.GothamBold; d.TextScaled = true; d.TextColor3 = Color3.new(1,1,1); d.ZIndex = 13; d.Parent = c; stroke(d, 1.5)
	bundleDescLabels[bnd.id] = d
	local btn = Instance.new("TextButton"); btn.Size = UDim2.new(0.36,0,0,46); btn.Position = UDim2.new(0.6,0,0,42)
	btn.BackgroundColor3 = Color3.fromRGB(24, 152, 52); btn.Text = "R$" .. bnd.price; btn.Font = Enum.Font.FredokaOne; btn.TextScaled = true; btn.TextColor3 = Color3.new(1,1,1); btn.ZIndex = 13; btn.Parent = c
	corner(btn, 10); stroke(btn, 2)
	btn.MouseButton1Click:Connect(function() ActionRequest:FireServer("buyBundle", bnd.id) end)
end

-- === 7) FLAVOR INDEX MODAL ===
local _, idxBody = makeModal("Index", "FLAVOR INDEX", Color3.fromRGB(218, 118, 42), 620, 440)
local igl = Instance.new("UIGridLayout"); igl.CellSize = UDim2.fromOffset(184, 150); igl.CellPadding = UDim2.fromOffset(12, 12); igl.HorizontalAlignment = Enum.HorizontalAlignment.Center; igl.Parent = idxBody
local indexCards = {}
for _, fl in ipairs(Config.FLAVORS) do
	local c = Instance.new("Frame"); c.BackgroundColor3 = fl.accentColor; c.ZIndex = 12; c.Parent = idxBody
	corner(c, 14); stroke(c, 3)
	local ic = Instance.new("TextLabel"); ic.Name = "Icon"; ic.Size = UDim2.new(1,0,0,50); ic.Position = UDim2.fromOffset(0,6); ic.BackgroundTransparency = 1
	ic.Text = fl.icon; ic.TextScaled = true; ic.ZIndex = 13; ic.Parent = c
	local nm = Instance.new("TextLabel"); nm.Name = "Title"; nm.Size = UDim2.new(1,-10,0,28); nm.Position = UDim2.fromOffset(5,56); nm.BackgroundTransparency = 1
	nm.Text = fl.name; nm.Font = Enum.Font.FredokaOne; nm.TextScaled = true; nm.TextColor3 = Color3.new(1,1,1); nm.ZIndex = 13; nm.Parent = c; stroke(nm, 2)
	local sub = Instance.new("TextLabel"); sub.Name = "Sub"; sub.Size = UDim2.new(1,-12,0,22); sub.Position = UDim2.fromOffset(6,84); sub.BackgroundTransparency = 1
	sub.Text = "Base " .. BigNumber.Money(fl.baseValue); sub.Font = Enum.Font.GothamBold; sub.TextScaled = true; sub.TextColor3 = Color3.fromRGB(255, 250, 224); sub.ZIndex = 13; sub.Parent = c
	local cb = Instance.new("TextButton"); cb.Name = "ClaimBtn"; cb.Size = UDim2.new(0.84,0,0,32); cb.Position = UDim2.new(0.08,0,1,-38)
	cb.BackgroundColor3 = Color3.fromRGB(108, 108, 128); cb.Text = "LOCKED"; cb.Font = Enum.Font.FredokaOne; cb.TextScaled = true; cb.TextColor3 = Color3.new(1,1,1); cb.ZIndex = 13; cb.Parent = c
	corner(cb, 8); stroke(cb, 2)
	cb.MouseButton1Click:Connect(function() ActionRequest:FireServer("claimIndexReward", fl.id) end)
	indexCards[fl.id] = c
end

-- === 8) INVESTORS / REBIRTH MODAL ===
local rebModal, rebBody = makeModal("Rebirth", "INVESTORS", Color3.fromRGB(192, 62, 232), 520, 340)
rebBody.ScrollingEnabled = false
local rebDesc = Instance.new("TextLabel"); rebDesc.Size = UDim2.new(1,-16,0,36); rebDesc.Position = UDim2.fromOffset(8,4); rebDesc.BackgroundTransparency = 1
rebDesc.Text = "These ice-cream lovers LOVE your scoops!"; rebDesc.Font = Enum.Font.FredokaOne; rebDesc.TextScaled = true; rebDesc.TextColor3 = Color3.fromRGB(255, 228, 255); rebDesc.ZIndex = 12; rebDesc.Parent = rebBody; stroke(rebDesc, 2)
local rebStat1 = Instance.new("TextLabel"); rebStat1.Size = UDim2.new(1,-16,0,32); rebStat1.Position = UDim2.fromOffset(8,48); rebStat1.BackgroundTransparency = 1
rebStat1.Text = "Each investor gives: +1% Cash FOREVER!"; rebStat1.Font = Enum.Font.FredokaOne; rebStat1.TextScaled = true; rebStat1.TextColor3 = Color3.fromRGB(108, 255, 148); rebStat1.ZIndex = 12; rebStat1.Parent = rebBody; stroke(rebStat1, 2)
local rebCur = Instance.new("TextLabel"); rebCur.Size = UDim2.new(1,-16,0,34); rebCur.Position = UDim2.fromOffset(8,90); rebCur.BackgroundTransparency = 1
rebCur.Text = "You have: 0 Investors"; rebCur.Font = Enum.Font.FredokaOne; rebCur.TextScaled = true; rebCur.TextColor3 = Color3.new(1,1,1); rebCur.ZIndex = 12; rebCur.Parent = rebBody; stroke(rebCur, 2)
local rebPend = Instance.new("TextLabel"); rebPend.Size = UDim2.new(1,-16,0,38); rebPend.Position = UDim2.fromOffset(8,128); rebPend.BackgroundTransparency = 1
rebPend.Text = "Rebirth to get: 0 Investors"; rebPend.Font = Enum.Font.FredokaOne; rebPend.TextScaled = true; rebPend.TextColor3 = Color3.fromRGB(255, 128, 212); rebPend.ZIndex = 12; rebPend.Parent = rebBody; stroke(rebPend, 2.2)
local rebNote = Instance.new("TextLabel"); rebNote.Size = UDim2.new(1,-16,0,22); rebNote.Position = UDim2.fromOffset(8,168); rebNote.BackgroundTransparency = 1
rebNote.Text = "Resets cash & wings. Keeps Game Passes & Index!"; rebNote.Font = Enum.Font.GothamBold; rebNote.TextScaled = true; rebNote.TextColor3 = Color3.fromRGB(200, 200, 224); rebNote.ZIndex = 12; rebNote.Parent = rebBody
local rebGo = Instance.new("TextButton"); rebGo.Size = UDim2.fromOffset(260, 56); rebGo.Position = UDim2.new(0.5,-130,0,198)
rebGo.BackgroundColor3 = Color3.fromRGB(238, 62, 168); rebGo.Text = "REBIRTH"; rebGo.Font = Enum.Font.FredokaOne; rebGo.TextScaled = true; rebGo.TextColor3 = Color3.new(1,1,1); rebGo.ZIndex = 12; rebGo.Parent = rebBody
corner(rebGo, 14); stroke(rebGo, 3.5)
rebGo.MouseButton1Click:Connect(function() ActionRequest:FireServer("rebirth") end)

btnShop.MouseButton1Click:Connect(function() toggleModal("Shop") end)
btnIndex.MouseButton1Click:Connect(function() toggleModal("Index") end)
btnRebirth.MouseButton1Click:Connect(function() toggleModal("Rebirth") end)
starterBtn.MouseButton1Click:Connect(function() ActionRequest:FireServer("buyStarterPack") end)

-- === REFRESH HUD FROM SERVER STATE ===
local function fmtTime(sec)
	sec = math.max(0, math.floor(sec))
	return string.format("%d:%02d", math.floor(sec / 60), sec % 60)
end

local lastCash = 0
local function refreshHUD()
	cashLbl.Text = BigNumber.Money(State.cash)
	if State.cash > lastCash then
		TweenService:Create(cashPill, TweenInfo.new(0.1, Enum.EasingStyle.Back), { Size = UDim2.fromOffset(230, 60) }):Play()
		task.delay(0.12, function() TweenService:Create(cashPill, TweenInfo.new(0.14), { Size = UDim2.fromOffset(220, 56) }):Play() end)
	end
	lastCash = State.cash

	carryPill.Visible = State.carryingCount > 0
	carryPill.Text = "Carrying: " .. State.carryingCount

	tutBar.Visible = (State.guideText ~= nil and State.guideText ~= "")
	tutLbl.Text = State.guideText or ""

	starterBtn.Visible = not State.starterBought
	local cbS = (State.potions and State.potions.cashBoost) or 0
	cashBoostBadge.Visible = cbS > 0; cbTime.Text = fmtTime(cbS)
	local csS = (State.potions and State.potions.customerSpeedBoost) or 0
	custBoostBadge.Visible = csS > 0; csTime.Text = fmtTime(csS)

	for _, gp in ipairs(Config.GAMEPASSES) do
		local b = passButtons[gp.id]
		if b then
			if State.passes and State.passes[gp.id] then
				b.Text = "OWNED"; b.BackgroundColor3 = Color3.fromRGB(92, 96, 118)
			else
				b.Text = "R$" .. gp.price; b.BackgroundColor3 = Color3.fromRGB(48, 214, 92)
			end
		end
	end

	for _, bnd in ipairs(Config.CASH_BUNDLES) do
		local d = bundleDescLabels[bnd.id]
		if d then
			local amt = math.floor((State.profitPerSec or 10) * bnd.seconds)
			d.Text = bnd.desc .. "\n(+" .. BigNumber.Money(amt) .. ")"
		end
	end

	local hasClaimable = false
	for _, fl in ipairs(Config.FLAVORS) do
		local card = indexCards[fl.id]
		if card then
			local disc = State.discovered and State.discovered[fl.id]
			local claimed = State.claimedIndex and State.claimedIndex[fl.id]
			if claimed then
				card.ClaimBtn.Text = "CLAIMED"; card.ClaimBtn.BackgroundColor3 = Color3.fromRGB(72, 168, 92)
				card.Icon.TextTransparency = 0
			elseif disc then
				hasClaimable = true
				card.ClaimBtn.Text = "CLAIM " .. BigNumber.Money(fl.indexReward)
				card.ClaimBtn.BackgroundColor3 = Color3.fromRGB(48, 214, 92)
				card.Icon.TextTransparency = 0
			else
				card.ClaimBtn.Text = "LOCKED"; card.ClaimBtn.BackgroundColor3 = Color3.fromRGB(92, 96, 118)
				card.Icon.TextTransparency = 0.55
			end
		end
	end
	btnIndex.Dot.Visible = hasClaimable
	btnRebirth.Dot.Visible = (State.pendingInvestors or 0) > 0

	rebCur.Text = "You have: " .. BigNumber.Format(State.investors or 0) .. " Investors"
	rebPend.Text = "Rebirth to get: " .. BigNumber.Format(State.pendingInvestors or 0) .. " Investors"
end

StateUpdate.OnClientEvent:Connect(function(snap)
	State = snap
	refreshHUD()
end)
OpenUI.OnClientEvent:Connect(function(name) toggleModal(name) end)
Notify.OnClientEvent:Connect(function(msg, kind) showToast(msg, kind) end)

-- === VFX HANDLER (Cash popups + Confetti bursts + SFX) ===
VFXEvent.OnClientEvent:Connect(function(kind, payload)
	if kind == "SFX" then
		playSFX(payload.name)
	elseif kind == "CashPopup" then
		local p = Instance.new("Part")
		p.Size = Vector3.new(0.2, 0.2, 0.2); p.Anchored = true; p.CanCollide = false; p.Transparency = 1
		p.Position = payload.pos; p.Parent = workspace
		local bb = Instance.new("BillboardGui"); bb.Size = UDim2.fromOffset(140, 44); bb.AlwaysOnTop = true; bb.Parent = p
		local l = Instance.new("TextLabel"); l.Size = UDim2.fromScale(1,1); l.BackgroundTransparency = 1
		l.Text = (payload.label or "") .. "+" .. BigNumber.Money(payload.amount)
		l.Font = Enum.Font.FredokaOne; l.TextScaled = true
		l.TextColor3 = Color3.fromRGB(88, 255, 132); l.Parent = bb; stroke(l, 2.5)
		TweenService:Create(p, TweenInfo.new(1.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = payload.pos + Vector3.new(0, 3.6, 0) }):Play()
		TweenService:Create(l, TweenInfo.new(1.1), { TextTransparency = 1 }):Play()
		task.delay(1.15, function() p:Destroy() end)
	elseif kind == "Confetti" then
		local p = Instance.new("Part")
		p.Size = Vector3.new(0.5,0.5,0.5); p.Anchored = true; p.CanCollide = false; p.Transparency = 1
		p.Position = payload.pos; p.Parent = workspace
		local pe = Instance.new("ParticleEmitter")
		pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		pe.Rate = 0; pe.Lifetime = NumberRange.new(0.9, 1.6); pe.Speed = NumberRange.new(8, 16)
		pe.SpreadAngle = Vector2.new(180, 180); pe.Size = NumberSequence.new(0.65, 0)
		pe.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 108, 182)),
			ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 232, 82)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(88, 224, 255)),
		})
		pe.Parent = p; pe:Emit(32)
		task.delay(2.0, function() p:Destroy() end)
	end
end)

-- === WIRE ALL WORLD SURFACEGUI BUTTONS (2x2 Upgrade Boards + Customer Speed Sign!) ===
task.spawn(function()
	local world = workspace:WaitForChild("IceCreamWorld")
	local plots = world:WaitForChild("Plots")
	for _, desc in ipairs(plots:GetDescendants()) do
		if desc:IsA("TextButton") and desc.Name == "BuyButton" then
			local wIdx = desc:GetAttribute("WingIdx")
			local uId = desc:GetAttribute("UpgradeId")
			if wIdx and uId then
				desc.MouseButton1Click:Connect(function()
					ActionRequest:FireServer("buyWingUpgrade", wIdx, uId)
				end)
			elseif desc.Parent and desc.Parent.Parent and desc.Parent.Parent.Parent and desc.Parent.Parent.Parent.Name == "BoardBody" then
				desc.MouseButton1Click:Connect(function()
					ActionRequest:FireServer("buyCustomerSpeed")
				end)
			end
		end
	end
end)

-- === ANIMATED GUIDE BEAM + RAINBOW ICE CREAM CYCLE ===
local guideBeam = Instance.new("Beam")
guideBeam.Width0 = 1.6; guideBeam.Width1 = 1.6
guideBeam.FaceCamera = false; guideBeam.LightEmission = 0.85
guideBeam.Transparency = NumberSequence.new(0.18)
guideBeam.Color = ColorSequence.new(Color3.fromRGB(118, 242, 255), Color3.fromRGB(255, 255, 255))
guideBeam.Texture = "rbxasset://textures/particles/sparkles_main.dds"
guideBeam.TextureMode = Enum.TextureMode.Wrap; guideBeam.TextureSpeed = -1.6; guideBeam.TextureLength = 3
local att0 = Instance.new("Attachment")
local att1 = Instance.new("Attachment")
local targetPart = Instance.new("Part")
targetPart.Size = Vector3.new(0.2, 0.2, 0.2); targetPart.Anchored = true; targetPart.CanCollide = false; targetPart.Transparency = 1
targetPart.Parent = workspace; att1.Parent = targetPart
guideBeam.Attachment0 = att0; guideBeam.Attachment1 = att1; guideBeam.Enabled = false; guideBeam.Parent = workspace

local hueT = 0
RunService.Heartbeat:Connect(function(dt)
	hueT = (hueT + dt * 0.45) % 1
	local rCol = Color3.fromHSV(hueT, 0.85, 1)
	for _, p in ipairs(CollectionService:GetTagged("RainbowIceCream")) do
		if p:IsA("BasePart") then p.Color = rCol end
	end

	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if hrp and State.guideTarget then
		att0.Parent = hrp
		att0.Position = Vector3.new(0, -2.0, 0)
		targetPart.Position = State.guideTarget + Vector3.new(0, 0.5, 0)
		guideBeam.Enabled = (hrp.Position - State.guideTarget).Magnitude > 6
	else
		guideBeam.Enabled = false
	end
end)
