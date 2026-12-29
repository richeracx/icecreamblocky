local CollectionService = game:GetService("CollectionService")
local ConeBuilder = {}

function ConeBuilder.MakeCone(parent, pos, flavor, mutation, scale)
	scale = scale or 1.0
	mutation = mutation or "normal"
	local m = Instance.new("Model")
	m.Name = "IceCreamCone"
	m:SetAttribute("FlavorId", flavor.id)
	m:SetAttribute("Mutation", mutation)

	local isGold = (mutation == "golden")
	local isRainbow = (mutation == "rainbow")

	local waffleCol = isGold and Color3.fromRGB(255, 206, 48) or Color3.fromRGB(224, 168, 108)
	local scoopCol = isGold and Color3.fromRGB(255, 222, 68) or (isRainbow and Color3.fromRGB(255, 96, 204) or flavor.scoopColor)
	local glazeCol = isGold and Color3.fromRGB(255, 240, 128) or (isRainbow and Color3.fromRGB(92, 238, 255) or flavor.glazeColor)
	local mat = isGold and Enum.Material.Foil or (isRainbow and Enum.Material.Neon or Enum.Material.SmoothPlastic)

	local parts = {}
	local cone = Instance.new("Part")
	cone.Name = "Waffle"; cone.Shape = Enum.PartType.Cylinder
	cone.Size = Vector3.new(0.85 * scale, 0.72 * scale, 0.72 * scale)
	cone.Color = waffleCol; cone.Material = isGold and Enum.Material.Foil or Enum.Material.WoodPlanks
	cone.Anchored = true; cone.CanCollide = false; cone.CastShadow = false
	cone.CFrame = CFrame.new(pos + Vector3.new(0, 0.42 * scale, 0)) * CFrame.Angles(0, 0, math.rad(90))
	cone.Parent = m; table.insert(parts, cone)

	local s1 = Instance.new("Part")
	s1.Name = "Scoop1"; s1.Shape = Enum.PartType.Ball
	s1.Size = Vector3.new(0.95 * scale, 0.85 * scale, 0.95 * scale)
	s1.Color = scoopCol; s1.Material = mat
	if isGold then s1.Reflectance = 0.35 end
	s1.Anchored = true; s1.CanCollide = false; s1.CastShadow = false
	s1.CFrame = CFrame.new(pos + Vector3.new(0, 1.05 * scale, 0))
	s1.Parent = m; table.insert(parts, s1)

	local s2 = Instance.new("Part")
	s2.Name = "Scoop2"; s2.Shape = Enum.PartType.Ball
	s2.Size = Vector3.new(0.72 * scale, 0.65 * scale, 0.72 * scale)
	s2.Color = glazeCol; s2.Material = mat
	if isGold then s2.Reflectance = 0.35 end
	s2.Anchored = true; s2.CanCollide = false; s2.CastShadow = false
	s2.CFrame = CFrame.new(pos + Vector3.new(0, 1.62 * scale, 0))
	s2.Parent = m; table.insert(parts, s2)

	local cherry = Instance.new("Part")
	cherry.Name = "Cherry"; cherry.Shape = Enum.PartType.Ball
	cherry.Size = Vector3.new(0.28 * scale, 0.28 * scale, 0.28 * scale)
	cherry.Color = isGold and Color3.fromRGB(255, 250, 180) or Color3.fromRGB(232, 38, 68)
	cherry.Material = Enum.Material.Glass; cherry.Reflectance = 0.3
	cherry.Anchored = true; cherry.CanCollide = false; cherry.CastShadow = false
	cherry.CFrame = CFrame.new(pos + Vector3.new(0, 2.02 * scale, 0))
	cherry.Parent = m

	if isGold or isRainbow then
		local pe = Instance.new("ParticleEmitter")
		pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		pe.Rate = isRainbow and 10 or 6
		pe.Lifetime = NumberRange.new(0.6, 1.1)
		pe.Speed = NumberRange.new(0.8, 1.8)
		pe.Size = NumberSequence.new(0.32 * scale, 0)
		pe.Color = isRainbow
			and ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 82, 182)),
				ColorSequenceKeypoint.new(0.5, Color3.fromRGB(82, 238, 255)),
				ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 238, 72)),
			})
			or ColorSequence.new(Color3.fromRGB(255, 224, 62), Color3.fromRGB(255, 252, 200))
		pe.Parent = s1
		if isRainbow then
			CollectionService:AddTag(s1, "RainbowIceCream")
			CollectionService:AddTag(s2, "RainbowIceCream")
		end
	end

	m.PrimaryPart = cone
	m.Parent = parent
	return m
end

return ConeBuilder
