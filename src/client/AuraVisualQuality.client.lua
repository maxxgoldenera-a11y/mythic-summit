--!strict
-- Client-only particle scaling for touch-first devices. Server aura ownership,
-- appearance, and gameplay remain unchanged; only local particle rate is reduced.
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local isTouchFirst = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
local RATE_SCALE = if isTouchFirst then 0.55 else 1
local connections: {[ParticleEmitter]: RBXScriptConnection} = {}

player:SetAttribute("MythicAuraParticleScale", RATE_SCALE)

local function bindEmitter(emitter: ParticleEmitter)
	if connections[emitter] then return end
	local serverRate = emitter.Rate
	local applying = false
	local function applyScale()
		if not emitter.Parent then return end
		applying = true
		emitter.Rate = if RATE_SCALE < 1 then math.max(1, math.floor(serverRate * RATE_SCALE)) else serverRate
		applying = false
	end
	connections[emitter] = emitter:GetPropertyChangedSignal("Rate"):Connect(function()
		if applying then return end
		serverRate = emitter.Rate
		applyScale()
	end)
	applyScale()
end

local function bindAura(character: Model)
	local function bindFolder(folder: Instance)
		if folder.Name ~= "MythicSummitAura" then return end
		for _, descendant in folder:GetDescendants() do
			if descendant:IsA("ParticleEmitter") then bindEmitter(descendant) end
		end
		folder.DescendantAdded:Connect(function(descendant)
			if descendant:IsA("ParticleEmitter") then bindEmitter(descendant) end
		end)
	end
	local existing = character:FindFirstChild("MythicSummitAura")
	if existing then bindFolder(existing) end
	character.ChildAdded:Connect(bindFolder)
end

player.CharacterAdded:Connect(bindAura)
if player.Character then bindAura(player.Character) end
player.CharacterRemoving:Connect(function(character)
	for emitter, connection in connections do
		if emitter:IsDescendantOf(character) then
			connection:Disconnect()
			connections[emitter] = nil
		end
	end
end)
