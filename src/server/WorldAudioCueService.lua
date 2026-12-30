--!strict
-- Server-authoritative audio cue triggers for important obstacle sections.
-- Story and discovery cues are set by their own server services.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")

local Service = {}
local connections: {[Instance]: RBXScriptConnection} = {}
local lastCue: {[number]: number} = {}
local COOLDOWN = 20
local DEFAULT_DURATION = 24

local function register(instance: Instance)
	if connections[instance] or not instance:IsA("BasePart") then return end
	local cue = instance:GetAttribute("CueName")
	if cue ~= "Obstacle" then
		warn("MYTHIC SUMMIT: MusicCueTrigger only accepts CueName=Obstacle:", instance:GetFullName())
		return
	end
	connections[instance] = instance.Touched:Connect(function(hit)
		local character = hit:FindFirstAncestorOfClass("Model")
		local player = if character then Players:GetPlayerFromCharacter(character) else nil
		if not player then return end
		local now = os.clock()
		if now - (lastCue[player.UserId] or 0) < COOLDOWN then return end
		local current = player:GetAttribute("MythicAudioCue")
		if current == "LonelySoul" or current == "Discovery" then return end
		lastCue[player.UserId] = now
		player:SetAttribute("MythicAudioCue", "Obstacle")
		local duration = math.clamp(tonumber(instance:GetAttribute("CueDuration")) or DEFAULT_DURATION, 5, 90)
		task.delay(duration, function()
			if player.Parent ~= Players or player:GetAttribute("MythicAudioCue") ~= "Obstacle" then return end
			local checkpoint = tonumber(player:GetAttribute("CheckpointId")) or 0
			player:SetAttribute("MythicAudioCue", if checkpoint >= 17 then "SummitApproach" else nil)
		end)
	end)
end

function Service.Init()
	for _, instance in CollectionService:GetTagged("MusicCueTrigger") do register(instance) end
	CollectionService:GetInstanceAddedSignal("MusicCueTrigger"):Connect(register)
	CollectionService:GetInstanceRemovedSignal("MusicCueTrigger"):Connect(function(instance)
		local connection = connections[instance]
		if connection then connection:Disconnect() end
		connections[instance] = nil
	end)
	Players.PlayerRemoving:Connect(function(player) lastCue[player.UserId] = nil end)
end

return Service
