local Players = game:GetService("Players")
local NPCBuilder = {}

-- Official R15 animation IDs (walk, run, idle, work/wave)
local ANIM_WALK = "rbxassetid://507777826"
local ANIM_IDLE = "rbxassetid://507766388"
local ANIM_WORK = "rbxassetid://507770239" -- cheerful wave/scoop gesture

local SKIN_TONES = {
	Color3.fromRGB(255, 224, 196),
	Color3.fromRGB(240, 200, 168),
	Color3.fromRGB(220, 174, 134),
	Color3.fromRGB(186, 132, 92),
	Color3.fromRGB(142, 96, 66),
	Color3.fromRGB(102, 68, 46),
}

local HAIR_IDS = {
	"63690008",   -- Pal Hair
	"376524487",  -- Orange Beanie with Black Hair
	"376548738",  -- Brown Charmer Hair
	"451220849",  -- Lavender Updo
	-- verified   -- Brown Hair
	"398673196",  -- Blonde Ponytail
	-- verified   -- Chestnut Bun
}

local CUSTOMER_COLORS = {
	{ shirt = Color3.fromRGB(255, 132, 178), pants = Color3.fromRGB(72, 96, 148) },
	{ shirt = Color3.fromRGB(92, 188, 255),  pants = Color3.fromRGB(52, 62, 84) },
	{ shirt = Color3.fromRGB(255, 208, 72),  pants = Color3.fromRGB(68, 78, 108) },
	{ shirt = Color3.fromRGB(118, 224, 152), pants = Color3.fromRGB(64, 58, 72) },
	{ shirt = Color3.fromRGB(188, 128, 255), pants = Color3.fromRGB(48, 52, 68) },
	{ shirt = Color3.fromRGB(255, 148, 92),  pants = Color3.fromRGB(78, 86, 108) },
	{ shirt = Color3.fromRGB(248, 248, 252), pants = Color3.fromRGB(232, 118, 158) },
}

local function attachAnim(rig, name, animId, looped, priority)
	local hum = rig:FindFirstChildOfClass("Humanoid")
	if not hum then return nil end
	local animator = hum:FindFirstChildOfClass("Animator") or Instance.new("Animator", hum)
	local anim = Instance.new("Animation")
	anim.Name = name
	anim.AnimationId = animId
	anim.Parent = animator
	local ok, track = pcall(function()
		return animator:LoadAnimation(anim)
	end)
	if ok and track then
		track.Looped = looped
		track.Priority = priority
		return track
	end
	return nil
end

local function addHatProp(rig, role, accentColor)
	local head = rig:FindFirstChild("Head")
	if not head then return end
	if role == "worker" then
		-- Cute puffed white/pastel chef toque hat!
		local band = Instance.new("Part")
		band.Name = "ChefBand"; band.Shape = Enum.PartType.Cylinder
		band.Size = Vector3.new(0.42, 1.38, 1.38); band.Color = accentColor or Color3.fromRGB(244, 132, 178)
		band.Material = Enum.Material.Fabric; band.CanCollide = false; band.Massless = true
		band.CFrame = head.CFrame * CFrame.new(0, 0.62, 0) * CFrame.Angles(0, 0, math.rad(90))
		local w = Instance.new("WeldConstraint"); w.Part0 = head; w.Part1 = band; w.Parent = band
		band.Parent = rig
		local puff = Instance.new("Part")
		puff.Name = "ChefPuff"; puff.Shape = Enum.PartType.Ball
		puff.Size = Vector3.new(1.55, 1.15, 1.55); puff.Color = Color3.fromRGB(255, 252, 248)
		puff.Material = Enum.Material.Fabric; puff.CanCollide = false; puff.Massless = true
		puff.CFrame = head.CFrame * CFrame.new(0, 1.15, 0)
		local w2 = Instance.new("WeldConstraint"); w2.Part0 = head; w2.Part1 = puff; w2.Parent = puff
		puff.Parent = rig
	elseif role == "restocker" then
		-- Cute delivery cap with visor!
		local dome = Instance.new("Part")
		dome.Name = "CapDome"; dome.Shape = Enum.PartType.Ball
		dome.Size = Vector3.new(1.36, 0.85, 1.36); dome.Color = Color3.fromRGB(48, 152, 232)
		dome.Material = Enum.Material.Fabric; dome.CanCollide = false; dome.Massless = true
		dome.CFrame = head.CFrame * CFrame.new(0, 0.56, 0)
		local w = Instance.new("WeldConstraint"); w.Part0 = head; w.Part1 = dome; w.Parent = dome
		dome.Parent = rig
		local brim = Instance.new("Part")
		brim.Name = "CapBrim"; brim.Size = Vector3.new(1.15, 0.14, 0.72)
		brim.Color = Color3.fromRGB(36, 118, 198); brim.Material = Enum.Material.Fabric
		brim.CanCollide = false; brim.Massless = true
		brim.CFrame = head.CFrame * CFrame.new(0, 0.48, -0.78)
		local w2 = Instance.new("WeldConstraint"); w2.Part0 = head; w2.Part1 = brim; w2.Parent = brim
		brim.Parent = rig
	elseif role == "manager" then
		-- Sleek dark sunglasses!
		local shades = Instance.new("Part")
		shades.Name = "Sunglasses"; shades.Size = Vector3.new(1.15, 0.34, 0.22)
		shades.Color = Color3.fromRGB(18, 18, 24); shades.Material = Enum.Material.Glass
		shades.Reflectance = 0.55; shades.CanCollide = false; shades.Massless = true
		shades.CFrame = head.CFrame * CFrame.new(0, 0.08, -0.62)
		local w = Instance.new("WeldConstraint"); w.Part0 = head; w.Part1 = shades; w.Parent = shades
		shades.Parent = rig
	end
end

local function addApron(rig, color)
	local ut = rig:FindFirstChild("UpperTorso")
	if not ut then return end
	local ap = Instance.new("Part")
	ap.Name = "Apron"; ap.Size = Vector3.new(1.65, 1.55, 0.12)
	ap.Color = color; ap.Material = Enum.Material.Fabric
	ap.CanCollide = false; ap.Massless = true
	ap.CFrame = ut.CFrame * CFrame.new(0, -0.15, -0.56)
	local w = Instance.new("WeldConstraint"); w.Part0 = ut; w.Part1 = ap; w.Parent = ap
	ap.Parent = rig
end

local function addTie(rig, color)
	local ut = rig:FindFirstChild("UpperTorso")
	if not ut then return end
	local t = Instance.new("Part")
	t.Name = "Tie"; t.Size = Vector3.new(0.28, 1.1, 0.12)
	t.Color = color; t.Material = Enum.Material.Fabric
	t.CanCollide = false; t.Massless = true
	t.CFrame = ut.CFrame * CFrame.new(0, -0.05, -0.55)
	local w = Instance.new("WeldConstraint"); w.Part0 = ut; w.Part1 = t; w.Parent = t
	t.Parent = rig
end

function NPCBuilder.Create(role, name, spawnPos, lookAtPos, parent, accentColor)
	local desc = Instance.new("HumanoidDescription")
	local skin = SKIN_TONES[math.random(1, #SKIN_TONES)]
	desc.HeadColor = skin; desc.LeftArmColor = skin; desc.RightArmColor = skin
	desc.LeftLegColor = skin; desc.RightLegColor = skin; desc.TorsoColor = skin

	local hairId = HAIR_IDS[math.random(1, #HAIR_IDS)]
	if role == "worker" then
		desc.TorsoColor = Color3.fromRGB(248, 248, 252)
		desc.LeftArmColor = Color3.fromRGB(248, 248, 252)
		desc.RightArmColor = Color3.fromRGB(248, 248, 252)
		desc.LeftLegColor = Color3.fromRGB(68, 76, 98)
		desc.RightLegColor = Color3.fromRGB(68, 76, 98)
		desc.HairAccessory = hairId
	elseif role == "restocker" then
		desc.TorsoColor = Color3.fromRGB(62, 168, 238)
		desc.LeftArmColor = skin; desc.RightArmColor = skin
		desc.LeftLegColor = Color3.fromRGB(48, 78, 138)
		desc.RightLegColor = Color3.fromRGB(48, 78, 138)
		desc.HairAccessory = hairId
	elseif role == "manager" then
		desc.TorsoColor = Color3.fromRGB(30, 32, 42)
		desc.LeftArmColor = Color3.fromRGB(30, 32, 42)
		desc.RightArmColor = Color3.fromRGB(30, 32, 42)
		desc.LeftLegColor = Color3.fromRGB(24, 26, 34)
		desc.RightLegColor = Color3.fromRGB(24, 26, 34)
		desc.HairAccessory = "63690008"
	else -- customer
		local pal = CUSTOMER_COLORS[math.random(1, #CUSTOMER_COLORS)]
		desc.TorsoColor = pal.shirt
		desc.LeftArmColor = pal.shirt
		desc.RightArmColor = pal.shirt
		desc.LeftLegColor = pal.pants
		desc.RightLegColor = pal.pants
		desc.HairAccessory = hairId
	end

	local ok, rig = pcall(function()
		return Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R15)
	end)
	if not ok or not rig then
		warn("[NPCBuilder] Failed to build R15 rig for " .. tostring(name))
		return nil
	end

	rig.Name = name
	local hum = rig:FindFirstChildOfClass("Humanoid")
	local hrp = rig:FindFirstChild("HumanoidRootPart")
	if hum then
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
		hum.WalkSpeed = (role == "restocker") and 11 or ((role == "customer") and 10 or 9.5)
		hum.AutoRotate = true
	end

	-- Non-colliding with players so crowded shops feel buttery smooth!
	for _, p in ipairs(rig:GetDescendants()) do
		if p:IsA("BasePart") then
			p.Anchored = false
			if p.Name ~= "HumanoidRootPart" then
				p.CanCollide = false
			end
		end
	end

	local startCF = CFrame.new(spawnPos)
	if lookAtPos then
		local flat = Vector3.new(lookAtPos.X, spawnPos.Y, lookAtPos.Z)
		if (flat - spawnPos).Magnitude > 0.2 then
			startCF = CFrame.lookAt(spawnPos, flat)
		end
	end
	rig:PivotTo(startCF)
	rig.Parent = parent

	-- Add crisp role accessories!
	addHatProp(rig, role, accentColor)
	if role == "worker" then
		addApron(rig, accentColor or Color3.fromRGB(244, 132, 178))
	elseif role == "restocker" then
		addApron(rig, Color3.fromRGB(255, 228, 128))
	elseif role == "manager" then
		addTie(rig, Color3.fromRGB(255, 208, 62))
		-- Iconic floating "2X Worker Speed" label above Manager!
		local head = rig:FindFirstChild("Head")
		if head then
			local bb = Instance.new("BillboardGui")
			bb.Size = UDim2.new(0, 160, 0, 44); bb.StudsOffset = Vector3.new(0, 2.3, 0); bb.MaxDistance = 42; bb.Parent = head
			local lbl = Instance.new("TextLabel"); lbl.Size = UDim2.fromScale(1,1); lbl.BackgroundTransparency = 1
			lbl.Text = "2X Worker Speed"; lbl.Font = Enum.Font.FredokaOne; lbl.TextScaled = true
			lbl.TextColor3 = Color3.fromRGB(82, 255, 132); lbl.Parent = bb
			Instance.new("UIStroke", lbl).Thickness = 2.5
		end
	end

	-- Network ownership stays on server for crisp unified NPC motion
	pcall(function()
		if hrp then hrp:SetNetworkOwner(nil) end
	end)

	-- Load real R15 Animator tracks!
	local tracks = {
		walk = attachAnim(rig, "Walk", ANIM_WALK, true, Enum.AnimationPriority.Movement),
		idle = attachAnim(rig, "Idle", ANIM_IDLE, true, Enum.AnimationPriority.Idle),
		work = attachAnim(rig, "Work", ANIM_WORK, true, Enum.AnimationPriority.Action),
	}
	if tracks.idle then tracks.idle:Play(0.1) end

	-- Automatic speed-matched walk/idle switching!
	if hum then
		hum.Running:Connect(function(speed)
			if speed > 0.8 then
				if tracks.work and tracks.work.IsPlaying then tracks.work:Stop(0.12) end
				if tracks.walk then
					if not tracks.walk.IsPlaying then tracks.walk:Play(0.15) end
					tracks.walk:AdjustSpeed(math.clamp(speed / 11.5, 0.5, 2.4))
				end
			else
				if tracks.walk and tracks.walk.IsPlaying then tracks.walk:Stop(0.18) end
				if tracks.idle and not tracks.idle.IsPlaying then tracks.idle:Play(0.2) end
			end
		end)
	end

	return rig, tracks
end

-- Attach a carried ice-cream base tub to an NPC (for Restocker!)
function NPCBuilder.AttachTub(rig, scoopColor)
	local existing = rig:FindFirstChild("CarriedTub")
	if existing then existing:Destroy() end
	local ut = rig:FindFirstChild("UpperTorso")
	if not ut then return end
	local m = Instance.new("Model"); m.Name = "CarriedTub"
	local tub = Instance.new("Part")
	tub.Shape = Enum.PartType.Cylinder; tub.Size = Vector3.new(1.1, 1.7, 1.7)
	tub.Color = Color3.fromRGB(168, 118, 78); tub.Material = Enum.Material.Wood
	tub.CanCollide = false; tub.Massless = true
	tub.CFrame = ut.CFrame * CFrame.new(0, 0.15, -1.55) * CFrame.Angles(0, 0, math.rad(90))
	local w = Instance.new("WeldConstraint"); w.Part0 = ut; w.Part1 = tub; w.Parent = tub
	tub.Parent = m
	local cream = Instance.new("Part")
	cream.Shape = Enum.PartType.Ball; cream.Size = Vector3.new(1.45, 0.95, 1.45)
	cream.Color = scoopColor or Color3.fromRGB(255, 248, 226); cream.Material = Enum.Material.SmoothPlastic
	cream.CanCollide = false; cream.Massless = true
	cream.CFrame = ut.CFrame * CFrame.new(0, 0.72, -1.55)
	local w2 = Instance.new("WeldConstraint"); w2.Part0 = ut; w2.Part1 = cream; w2.Parent = cream
	cream.Parent = m
	m.Parent = rig
end

function NPCBuilder.RemoveTub(rig)
	local t = rig:FindFirstChild("CarriedTub")
	if t then t:Destroy() end
end

return NPCBuilder
