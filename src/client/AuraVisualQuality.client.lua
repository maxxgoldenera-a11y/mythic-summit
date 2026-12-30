--!strict
-- Client-only particle scaling for touch-first devices. It applies to every
-- replicated character aura, without changing server ownership or gameplay.
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local TOUCH_RATE_SCALE = if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then 0.55 else 1
local folderConnections: {[Instance]: {RBXScriptConnection}} = {}
local emitterConnections: {[ParticleEmitter]: {RBXScriptConnection}} = {}

local function cleanupEmitter(emitter: ParticleEmitter)
	local connections = emitterConnections[emitter]
	if not connections then return end
	for _, connection in connections do connection:Disconnect() end
	emitterConnections[emitter] = nil
end

local function bindFolder(folder: Instance)
	if folder.Name ~= "MythicSummitAura" or folderConnections[folder] then return end
	local function updateEmitter(emitter: ParticleEmitter)
		local baseRate = tonumber(emitter:GetAttribute("BaseRate")) or emitter.Rate
		local multiplier = tonumber(folder:GetAttribute("ParticleRateMultiplier")) or 1
		local desired = math.max(1, math.floor(baseRate * multiplier * TOUCH_RATE_SCALE))
		if math.abs(emitter.Rate - desired) > 0.001 then
			emitter:SetAttribute("MythicLocalRateApply", true)
			emitter.Rate = desired
			emitter:SetAttribute("MythicLocalRateApply", nil)
		end
	end
	local function bindEmitter(emitter: ParticleEmitter)
		if emitterConnections[emitter] then return end
		local connections = {}
		emitterConnections[emitter] = connections
		table.insert(connections, emitter:GetPropertyChangedSignal("Rate"):Connect(function()
			if emitter:GetAttribute("MythicLocalRateApply") == true then return end
			updateEmitter(emitter)
		end))
		table.insert(connections, emitter:GetAttributeChangedSignal("BaseRate"):Connect(function()
			updateEmitter(emitter)
		end))
		table.insert(connections, emitter.AncestryChanged:Connect(function()
			if not emitter:IsDescendantOf(folder) then cleanupEmitter(emitter) end
		end))
		updateEmitter(emitter)
	end
	local function updateAll()
		for _, descendant in folder:GetDescendants() do
			if descendant:IsA("ParticleEmitter") then bindEmitter(descendant) end
		end
	end
	updateAll()
	local connections = {}
	folderConnections[folder] = connections
	table.insert(connections, folder.DescendantAdded:Connect(function(descendant)
		if descendant:IsA("ParticleEmitter") then bindEmitter(descendant) end
	end))
	table.insert(connections, folder:GetAttributeChangedSignal("ParticleRateMultiplier"):Connect(updateAll))
	table.insert(connections, folder.AncestryChanged:Connect(function()
		if not folder:IsDescendantOf(Workspace) then
			for _, connection in connections do connection:Disconnect() end
			folderConnections[folder] = nil
			for emitter in emitterConnections do
				if emitter:IsDescendantOf(folder) then cleanupEmitter(emitter) end
			end
		end
	end))
end

for _, instance in Workspace:GetDescendants() do
	if instance.Name == "MythicSummitAura" then bindFolder(instance) end
end
Workspace.DescendantAdded:Connect(function(instance)
	if instance.Name == "MythicSummitAura" then bindFolder(instance) end
end)
