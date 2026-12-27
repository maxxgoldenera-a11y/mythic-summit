--!strict
-- Server-created effects replicate to every player (Full Visibility).
-- Visuals are cosmetic only and never modify character physics.
local AuraEffects = {}
local ACTIVE_FOLDER = "MythicSummitAura"

local function makeEmitter(parent: Instance, color: Color3, accent: Color3, rate: number, size: number, speed: number, lifetime: number): ParticleEmitter
	local emitter = Instance.new("ParticleEmitter")
	emitter.Name = "AuraParticle"
	emitter.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	emitter.Color = ColorSequence.new(color, accent)
	emitter.LightEmission = 0.8
	emitter.LightInfluence = 0
	emitter.Rate = rate
	emitter.Lifetime = NumberRange.new(lifetime * 0.7, lifetime)
	emitter.Speed = NumberRange.new(speed * 0.5, speed)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Rotation = NumberRange.new(0, 360)
	emitter.RotSpeed = NumberRange.new(-45, 45)
	emitter.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, size * 0.45),
		NumberSequenceKeypoint.new(0.5, size),
		NumberSequenceKeypoint.new(1, 0),
	})
	emitter.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.12),
		NumberSequenceKeypoint.new(1, 1),
	})
	emitter.Parent = parent
	return emitter
end

function AuraEffects.Clear(character: Model)
	local existing = character:FindFirstChild(ACTIVE_FOLDER)
	if existing then existing:Destroy() end
end

function AuraEffects.Apply(character: Model, definition, adaptiveState: string?)
	AuraEffects.Clear(character)
	local root = character:FindFirstChild("HumanoidRootPart")
	local torso = character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso")
	if not root or not root:IsA("BasePart") then return end

	local folder = Instance.new("Folder")
	folder.Name = ACTIVE_FOLDER
	folder:SetAttribute("AuraId", definition.Id)
	folder:SetAttribute("Tier", definition.Tier)
	folder.Parent = character

	local rootAttachment = Instance.new("Attachment")
	rootAttachment.Name = "AuraRootAttachment"
	rootAttachment.Parent = root
	makeEmitter(rootAttachment, definition.Color, definition.Accent, definition.Rate, if definition.Tier == "Mythic" then 0.8 else 0.55, 1.2, 1.4)

	if torso and torso:IsA("BasePart") then
		local torsoAttachment = Instance.new("Attachment")
		torsoAttachment.Name = "AuraTorsoAttachment"
		torsoAttachment.Position = Vector3.new(0, 0.2, 0)
		torsoAttachment.Parent = torso
		makeEmitter(torsoAttachment, definition.Accent, definition.Color, math.max(2, math.floor(definition.Rate * 0.55)), 0.35, 0.7, 1.1)
	end

	local light = Instance.new("PointLight")
	light.Name = "AuraLight"
	light.Color = definition.Color
	light.Brightness = if definition.Tier == "Mythic" then 1.1 else 0.55
	light.Range = if definition.Tier == "Mythic" then 9 else 6
	light.Shadows = false
	light.Parent = rootAttachment

	folder:SetAttribute("AdaptiveState", adaptiveState or "Idle")
end

function AuraEffects.SetAdaptiveState(character: Model, state: string, definition)
	local folder = character:FindFirstChild(ACTIVE_FOLDER)
	if not folder then return end
	folder:SetAttribute("AdaptiveState", state)
	local multiplier = if state == "Jump" then 1.35 elseif state == "Landing" then 1.6 elseif state == "Movement" then 1.15 else 0.72
	for _, descendant in folder:GetDescendants() do
		if descendant:IsA("ParticleEmitter") then
			descendant.Rate = math.max(1, math.floor(definition.Rate * multiplier))
		elseif descendant:IsA("PointLight") then
			descendant.Brightness = (if definition.Tier == "Mythic" then 1.1 else 0.55) * (if state == "Landing" then 1.2 else 1)
		end
	end
end

return AuraEffects
