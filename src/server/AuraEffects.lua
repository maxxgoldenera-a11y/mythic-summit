--!strict
-- Server-created effects replicate to every player (Full Visibility).
-- Visuals are cosmetic only and never modify character physics.
local AuraEffects = {}
local ACTIVE_FOLDER = "MythicSummitAura"
local ROOT_ATTACHMENT = "AuraRootAttachment"
local TORSO_ATTACHMENT = "AuraTorsoAttachment"

local function makeEmitter(parent: Instance, color: Color3, accent: Color3, rate: number, size: number, speed: number, lifetime: number, style: string): ParticleEmitter
	local emitter = Instance.new("ParticleEmitter")
	emitter.Name = "AuraParticle"
	emitter.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	emitter.Color = ColorSequence.new(color, accent)
	emitter.LightEmission = 0.8
	emitter.LightInfluence = 0
	emitter.Rate = rate
	emitter:SetAttribute("BaseRate", rate)
	emitter.Lifetime = NumberRange.new(lifetime * 0.7, lifetime)
	emitter.Speed = NumberRange.new(speed * 0.5, speed)
	emitter.SpreadAngle = Vector2.new(180, 180)
	local styleShape = {
		Cosmos = {shape = Enum.ParticleEmitterShape.Box, style = Enum.ParticleEmitterShapeStyle.Volume, direction = Enum.NormalId.Top},
		Seraphim = {shape = Enum.ParticleEmitterShape.Disc, style = Enum.ParticleEmitterShapeStyle.Surface, direction = Enum.NormalId.Top},
		Genesis = {shape = Enum.ParticleEmitterShape.Box, style = Enum.ParticleEmitterShapeStyle.Volume, direction = Enum.NormalId.Top},
		Aurora = {shape = Enum.ParticleEmitterShape.Disc, style = Enum.ParticleEmitterShapeStyle.Surface, direction = Enum.NormalId.Top},
		Eclipse = {shape = Enum.ParticleEmitterShape.Disc, style = Enum.ParticleEmitterShapeStyle.Surface, direction = Enum.NormalId.Top},
		Solar = {shape = Enum.ParticleEmitterShape.Box, style = Enum.ParticleEmitterShapeStyle.Volume, direction = Enum.NormalId.Top},
		Frost = {shape = Enum.ParticleEmitterShape.Disc, style = Enum.ParticleEmitterShapeStyle.Volume, direction = Enum.NormalId.Top},
		Ember = {shape = Enum.ParticleEmitterShape.Box, style = Enum.ParticleEmitterShapeStyle.Surface, direction = Enum.NormalId.Top},
	}
	local shape = styleShape[style]
	if shape then
		emitter.Shape = shape.shape
		emitter.ShapeStyle = shape.style
		emitter.EmissionDirection = shape.direction
	end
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

local function getAttachments(character: Model)
	local root = character:FindFirstChild("HumanoidRootPart")
	local torso = character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso")
	local rootAttachment = root and root:FindFirstChild(ROOT_ATTACHMENT)
	local torsoAttachment = torso and torso:FindFirstChild(TORSO_ATTACHMENT)
	return rootAttachment, torsoAttachment
end

function AuraEffects.Clear(character: Model)
	local rootAttachment, torsoAttachment = getAttachments(character)
	if rootAttachment then rootAttachment:Destroy() end
	if torsoAttachment then torsoAttachment:Destroy() end
	local folder = character:FindFirstChild(ACTIVE_FOLDER)
	if folder then folder:Destroy() end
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
	folder:SetAttribute("AdaptiveState", adaptiveState or "Idle")
	folder:SetAttribute("Style", definition.Style)
	folder:SetAttribute("EnvironmentZone", "Base Camp")
	folder.Parent = character

	local rootAttachment = Instance.new("Attachment")
	rootAttachment.Name = ROOT_ATTACHMENT
	rootAttachment.Parent = root
	makeEmitter(rootAttachment, definition.Color, definition.Accent, definition.Rate, if definition.Tier == "Mythic" then 0.8 else 0.55, 1.2, 1.4, definition.Style)

	if torso and torso:IsA("BasePart") then
		local torsoAttachment = Instance.new("Attachment")
		torsoAttachment.Name = TORSO_ATTACHMENT
		torsoAttachment.Position = Vector3.new(0, 0.2, 0)
		torsoAttachment.Parent = torso
		makeEmitter(torsoAttachment, definition.Accent, definition.Color, math.max(2, math.floor(definition.Rate * 0.55)), 0.35, 0.7, 1.1, definition.Style)
	end

	if definition.Tier == "Mythic" then
		local highlight = Instance.new("Highlight")
		highlight.Name = "AuraMythicHighlight"
		highlight.Adornee = character
		highlight.FillColor = definition.Color
		highlight.OutlineColor = definition.Accent
		highlight.FillTransparency = 0.94
		highlight.OutlineTransparency = 0.58
		highlight.DepthMode = Enum.HighlightDepthMode.Occluded
		highlight.Parent = folder
		makeEmitter(rootAttachment, definition.Accent, definition.Color, math.max(3, math.floor(definition.Rate * 0.35)), 0.28, 1.8, 1.7, definition.Style)
	end

	local light = Instance.new("PointLight")
	light.Name = "AuraLight"
	light.Color = definition.Color
	light.Brightness = if definition.Tier == "Mythic" then 1.1 else 0.55
	light:SetAttribute("BaseBrightness", light.Brightness)
	light.Range = if definition.Tier == "Mythic" then 9 else 6
	light.Shadows = false
	light.Parent = rootAttachment
end

function AuraEffects.SetEnvironment(character: Model, zone: string?, definition)
	local folder = character:FindFirstChild(ACTIVE_FOLDER)
	if not folder then return end
	local allowed = {
		["Whispering Forest"] = true,
		["Azure Falls"] = true,
		["Forgotten Ridge"] = true,
		["Frozen Reverie"] = true,
		["Heaven's Edge"] = true,
		["Celestial Summit"] = true,
		["Base Camp"] = true,
	}
	local selectedZone = if typeof(zone) == "string" and allowed[zone] then zone else "Base Camp"
	folder:SetAttribute("EnvironmentZone", selectedZone)
	AuraEffects.SetAdaptiveState(character, folder:GetAttribute("AdaptiveState") or "Idle", definition)
end

function AuraEffects.SetAdaptiveState(character: Model, state: string, definition)
	local folder = character:FindFirstChild(ACTIVE_FOLDER)
	if not folder then return end
	folder:SetAttribute("AdaptiveState", state)
	local stateMultiplier = if state == "Jump" then 1.35 elseif state == "Landing" then 1.6 elseif state == "Movement" then 1.15 else 0.72
	local zone = folder:GetAttribute("EnvironmentZone")
	local zoneMultipliers = {
		["Whispering Forest"] = 0.92,
		["Azure Falls"] = 0.9,
			["Forgotten Ridge"] = 1,
			["Frozen Reverie"] = 0.82,
			["Heaven's Edge"] = 1.08,
			["Celestial Summit"] = 1.15,
			["Base Camp"] = 1,
		}
	local multiplier = stateMultiplier * (zoneMultipliers[zone] or 1)
	local rootAttachment, torsoAttachment = getAttachments(character)
	for _, attachment in {rootAttachment, torsoAttachment} do
		if attachment then
			for _, descendant in attachment:GetDescendants() do
				if descendant:IsA("ParticleEmitter") then
					local configuredRate = descendant:GetAttribute("BaseRate")
					local baseRate = if typeof(configuredRate) == "number" then configuredRate else if attachment.Name == ROOT_ATTACHMENT then definition.Rate else math.max(2, math.floor(definition.Rate * 0.55))
					descendant.Rate = math.max(1, math.floor(baseRate * multiplier))
				elseif descendant:IsA("PointLight") then
					descendant.Brightness = (if definition.Tier == "Mythic" then 1.1 else 0.55) * (if state == "Landing" then 1.2 else 1)
				end
			end
		end
	end
end

return AuraEffects
