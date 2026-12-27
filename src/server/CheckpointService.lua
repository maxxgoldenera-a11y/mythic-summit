--!strict
-- 18 sequential checkpoints. Tag each BasePart "Checkpoint" and set CheckpointId 1..18.
-- Checkpoints are session-only in this release candidate; persistence is a later migration.
local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")

local CheckpointService = {}
local checkpointCFrames: {[number]: CFrame} = {}
local checkpointParts: {[number]: BasePart} = {}
local playerCheckpoint: {[number]: number} = {}
local touchDebounce: {[number]: number} = {}
local TOTAL_CHECKPOINTS = 18
local TOUCH_COOLDOWN = 0.65

local DEFINITIONS = {
	[1] = "Whispering Forest - Forest Trail",
	[2] = "Whispering Forest - Fallen Timber",
	[3] = "Whispering Forest - Forest Camp",
	[4] = "Azure Falls - River Stones",
	[5] = "Azure Falls - Hanging Bridge",
	[6] = "Azure Falls - Upper Falls",
	[7] = "Forgotten Ridge - Ruined Gate",
	[8] = "Forgotten Ridge - Pillar Run",
	[9] = "Forgotten Ridge - Broken Archive",
	[10] = "Frozen Reverie - Ice Cavern",
	[11] = "Frozen Reverie - Frozen Steps",
	[12] = "Frozen Reverie - Glacier Rest",
	[13] = "Heaven's Edge - Windward Ledge",
	[14] = "Heaven's Edge - Sky Bridges",
	[15] = "Heaven's Edge - Needle Ascent",
	[16] = "Heaven's Edge - Last Refuge",
	[17] = "Celestial Summit - Cloud Gate",
	[18] = "Celestial Summit - Eternal Echo",
}

local function registerCheckpoint(instance: Instance)
	if not instance:IsA("BasePart") then
		warn("Checkpoint tag must be on a BasePart:", instance:GetFullName())
		return
	end
	local id = instance:GetAttribute("CheckpointId")
	if typeof(id) ~= "number" or id % 1 ~= 0 or id < 1 or id > TOTAL_CHECKPOINTS then
		warn("CheckpointId must be an integer from 1 to 18:", instance:GetFullName())
		return
	end
	if checkpointParts[id] and checkpointParts[id] ~= instance then
		warn("Duplicate CheckpointId", id, "— only one checkpoint may use each ID.")
		return
	end
	checkpointParts[id] = instance
	checkpointCFrames[id] = instance.CFrame
	instance:SetAttribute("CheckpointName", DEFINITIONS[id])
	instance.Touched:Connect(function(hit)
		local character = hit:FindFirstAncestorOfClass("Model")
		local player = character and Players:GetPlayerFromCharacter(character)
		if not player then return end
		local now = os.clock()
		if now - (touchDebounce[player.UserId] or 0) < TOUCH_COOLDOWN then return end
		touchDebounce[player.UserId] = now
		local current = playerCheckpoint[player.UserId] or 0
		if id == current + 1 then
			playerCheckpoint[player.UserId] = id
			player:SetAttribute("CheckpointId", id)
			player:SetAttribute("CheckpointName", DEFINITIONS[id])
			player:SetAttribute("CheckpointNotice", DEFINITIONS[id])
		elseif id > current + 1 then
			-- Prevent skipping route sections by touching a later checkpoint.
			return
		end
	end)
end

function CheckpointService.GetCheckpointId(player: Player): number
	return playerCheckpoint[player.UserId] or 0
end

function CheckpointService.RespawnAtCheckpoint(player: Player, character: Model)
	local id = playerCheckpoint[player.UserId] or 0
	local target = checkpointCFrames[id]
	if not target then return end
	local root = character:WaitForChild("HumanoidRootPart", 10)
	if root and root:IsA("BasePart") and character.Parent then
		character:PivotTo(target + Vector3.new(0, 4, 0))
	end
end

function CheckpointService.Init()
	for _, instance in CollectionService:GetTagged("Checkpoint") do registerCheckpoint(instance) end
	CollectionService:GetInstanceAddedSignal("Checkpoint"):Connect(registerCheckpoint)
	Players.PlayerAdded:Connect(function(player)
		player.CharacterAdded:Connect(function(character)
			task.defer(CheckpointService.RespawnAtCheckpoint, player, character)
		end)
	end)
	for _, player in Players:GetPlayers() do
		player.CharacterAdded:Connect(function(character)
			task.defer(CheckpointService.RespawnAtCheckpoint, player, character)
		end)
	end
	Players.PlayerRemoving:Connect(function(player)
		playerCheckpoint[player.UserId] = nil
		touchDebounce[player.UserId] = nil
	end)
end

return CheckpointService
