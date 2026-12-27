--!strict
-- MYTHIC SUMMIT — session-only checkpoint starter.
-- Tag checkpoint BaseParts with CollectionService tag "Checkpoint".
-- Add numeric attribute "CheckpointId" in ascending route order.
-- This module does not persist checkpoints across sessions.

local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")

local CheckpointService = {}

local checkpointCFrames: {[number]: CFrame} = {}
local playerCheckpoint: {[number]: number} = {}
local touchDebounce: {[number]: number} = {}

local TOUCH_COOLDOWN = 1

local function registerCheckpoint(instance: Instance)
	if not instance:IsA("BasePart") then
		warn("Checkpoint tag must be applied to a BasePart:", instance:GetFullName())
		return
	end

	local id = instance:GetAttribute("CheckpointId")
	if typeof(id) ~= "number" or id % 1 ~= 0 or id < 1 then
		warn("Checkpoint requires positive integer CheckpointId:", instance:GetFullName())
		return
	end

	checkpointCFrames[id] = instance.CFrame
	instance.Touched:Connect(function(hit)
		local character = hit:FindFirstAncestorOfClass("Model")
		if not character then return end
		local player = Players:GetPlayerFromCharacter(character)
		if not player then return end

		local now = os.clock()
		local lastTouch = touchDebounce[player.UserId] or 0
		if now - lastTouch < TOUCH_COOLDOWN then return end
		touchDebounce[player.UserId] = now

		local current = playerCheckpoint[player.UserId] or 0
		if id > current then
			playerCheckpoint[player.UserId] = id
			player:SetAttribute("CheckpointId", id)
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
	if root and root:IsA("BasePart") then
		character:PivotTo(target + Vector3.new(0, 4, 0))
	end
end

function CheckpointService.Init()
	for _, instance in CollectionService:GetTagged("Checkpoint") do
		registerCheckpoint(instance)
	end
	CollectionService:GetInstanceAddedSignal("Checkpoint"):Connect(registerCheckpoint)

	Players.PlayerAdded:Connect(function(player)
		player.CharacterAdded:Connect(function(character)
			CheckpointService.RespawnAtCheckpoint(player, character)
		end)
	end)

	Players.PlayerRemoving:Connect(function(player)
		playerCheckpoint[player.UserId] = nil
		touchDebounce[player.UserId] = nil
	end)
end

return CheckpointService
