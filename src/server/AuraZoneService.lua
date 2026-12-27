--!strict
-- Optional map-zone bridge for Adaptive Aura environmental intensity.
-- Tag invisible/transparent zone volume Parts with CollectionService tag "AuraZone"
-- and set their string attribute "ZoneName" to one of the supported names.
local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")

local AuraZoneService = {}
local ZONE_NAMES = {
	["Base Camp"] = true,
	["Whispering Forest"] = true,
	["Azure Falls"] = true,
	["Forgotten Ridge"] = true,
	["Frozen Reverie"] = true,
	["Heaven's Edge"] = true,
	["Celestial Summit"] = true,
}
local connections: {[Instance]: RBXScriptConnection} = {}

local function attach(instance: Instance)
	if not instance:IsA("BasePart") or connections[instance] then return end
	local zoneName = instance:GetAttribute("ZoneName")
	if typeof(zoneName) ~= "string" or not ZONE_NAMES[zoneName] then
		warn("MYTHIC SUMMIT: AuraZone part has an invalid ZoneName attribute:", instance:GetFullName())
		return
	end

	connections[instance] = instance.Touched:Connect(function(hit)
		local character = hit:FindFirstAncestorOfClass("Model")
		if not character or not character:FindFirstChildOfClass("Humanoid") then return end
		local player = Players:GetPlayerFromCharacter(character)
		if not player or player:GetAttribute("CurrentMountainZone") == zoneName then return end
		player:SetAttribute("CurrentMountainZone", zoneName)
	end)
end

function AuraZoneService.Init()
	for _, instance in CollectionService:GetTagged("AuraZone") do attach(instance) end
	CollectionService:GetInstanceAddedSignal("AuraZone"):Connect(attach)
	CollectionService:GetInstanceRemovedSignal("AuraZone"):Connect(function(instance)
		local connection = connections[instance]
		if connection then connection:Disconnect() end
		connections[instance] = nil
	end)
end

return AuraZoneService
