--!strict
-- Persistent, sequential checkpoints for the 18-stage MYTHIC SUMMIT route.
-- Tag each checkpoint BasePart with "Checkpoint" and set CheckpointId to 1..18.
-- DataStore failures fail closed: players cannot advance or earn a summit until
-- their checkpoint record has loaded successfully.
local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local HttpService = game:GetService("HttpService")
local DataStoreService = require(script.Parent.LocalTestDataStores)

local Config = require(script.Parent.Config)
local Session = require(script.Parent.ProfileSessionCoordinator)
local checkpointStore = DataStoreService:GetDataStore(Config.DataStores.Checkpoints)

local CheckpointService = {}
local checkpointCFrames: {[number]: CFrame} = {}
local checkpointParts: {[number]: BasePart} = {}
local checkpointConnections: {[Instance]: RBXScriptConnection} = {}
local playerCheckpoint: {[number]: number} = {}
local playerExpeditionId: {[number]: string} = {}
local playerReady: {[number]: boolean} = {}
local playerGeneration: {[number]: number} = {}
local playerLoadFailed: {[number]: Player} = {}
local touchDebounce: {[number]: number} = {}
local saving: {[number]: boolean} = {}
local lastCheckpointAt: {[number]: number} = {}
local runEligible: {[number]: boolean} = {}
local runStartedAt: {[number]: number} = {}
local runStartCharacter: {[number]: Model} = {}
local awaitingRunSpawn: {[number]: boolean} = {}

local TOTAL_CHECKPOINTS = 18
local TOUCH_COOLDOWN = 0.65
-- Generous lower bound to reject instant checkpoint teleports while allowing
-- normal sprint/jump movement. Segment distance adds a proportional travel floor.
local MIN_CHECKPOINT_TRAVEL_SECONDS = 2.5
local MAX_CHECKPOINT_TRAVEL_SECONDS = 18
local RUN_START_DISTANCE = 6
local MIN_RECORDED_RUN_SECONDS = 30
local MAX_RECORDED_RUN_SECONDS = 24 * 60 * 60
local ASSUMED_MAX_ROUTE_SPEED = 55
local LOAD_ATTEMPTS = 3
local SAVE_ATTEMPTS = 3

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

local function dataKey(userId: number): string
	return tostring(userId)
end

local function isPlayerReady(player: Player): boolean
	local generation = Session.GetGeneration(player)
	return playerReady[player.UserId] == true and generation ~= nil
		and playerGeneration[player.UserId] == generation
end

-- A timed run is eligible only when the player begins a fresh expedition at
-- Base Camp. The server starts the clock after observing deliberate movement
-- away from the spawn point; a rejoin at a later checkpoint cannot create a PB.
-- This is a server-observed personal-best timer, not proof of obstacle completion
-- or a complete anti-cheat system; public ranked boards remain gated on validation.
local function armRunTimer(player: Player, character: Model)
	local userId = player.UserId
	if not isPlayerReady(player) or not runEligible[userId] or awaitingRunSpawn[userId]
		or runStartedAt[userId] or (playerCheckpoint[userId] or 0) ~= 0 then
		return
	end
	if runStartCharacter[userId] == character then return end
	runStartCharacter[userId] = character

	task.spawn(function()
		local root = character:WaitForChild("HumanoidRootPart", 10)
		local humanoid = character:WaitForChild("Humanoid", 10)
		if not root or not root:IsA("BasePart") or not humanoid or not humanoid:IsA("Humanoid")
			or player.Parent ~= Players or player.Character ~= character or not isPlayerReady(player) then
			if runStartCharacter[userId] == character then runStartCharacter[userId] = nil end
			return
		end

		local origin = root.Position
		while player.Parent == Players and player.Character == character and isPlayerReady(player)
			and runEligible[userId] and not runStartedAt[userId] do
			if humanoid.MoveDirection.Magnitude > 0.1 and (root.Position - origin).Magnitude >= RUN_START_DISTANCE then
				runStartedAt[userId] = os.clock()
				player:SetAttribute("RunStartedAtUnix", os.time())
				player:SetAttribute("RunStarted", true)
				if player:GetAttribute("WindrunnerBootsEquipped") ~= true then player:SetAttribute("WindrunnerRunBaselineValid", false) end
				runStartCharacter[userId] = nil
				return
			end
			task.wait(0.1)
		end
		if runStartCharacter[userId] == character then runStartCharacter[userId] = nil end
	end)
end

local function loadPlayer(player: Player)
	if not Session.WaitForReady(player) then
		playerLoadFailed[player.UserId] = player
		player:SetAttribute("CheckpointDataReady", false)
		player:SetAttribute("CheckpointStatus", "Profile session unavailable. Please rejoin and try again.")
		return
	end
	local generation = Session.GetGeneration(player)
	if not generation then
		playerLoadFailed[player.UserId] = true
		player:SetAttribute("CheckpointDataReady", false)
		player:SetAttribute("CheckpointStatus", "Profile session unavailable. Please rejoin and try again.")
		return
	end
	local userId = player.UserId
	local success = false
	local loadedId = 0
	local expeditionId = ""

	for attempt = 1, LOAD_ATTEMPTS do
		local ok, result = pcall(function()
			return checkpointStore:GetAsync(dataKey(userId))
		end)
		if ok then
			success = true
			if typeof(result) == "table" and result.SessionGeneration == generation then
				loadedId = math.clamp(math.floor(tonumber(result.CheckpointId) or 0), 0, TOTAL_CHECKPOINTS)
				expeditionId = if typeof(result.ExpeditionId) == "string" then result.ExpeditionId else ""
			else
				warn("MYTHIC SUMMIT: checkpoint session generation mismatch for", userId)
				success = false
			end
			break
		end
		warn("MYTHIC SUMMIT: checkpoint load attempt failed for", userId, result)
		task.wait(attempt * 2)
	end

	if player.Parent ~= Players then return end
	if not Session.IsReady(player) or Session.GetGeneration(player) ~= generation then
		playerLoadFailed[userId] = player
		player:SetAttribute("CheckpointDataReady", false)
		player:SetAttribute("CheckpointStatus", "Profile session lost. Please rejoin and try again.")
		return
	end
	if not success then
		playerLoadFailed[userId] = true
		player:SetAttribute("CheckpointDataReady", false)
		player:SetAttribute("CheckpointStatus", "Checkpoint data unavailable. Please rejoin and try again.")
		return
	end

	if expeditionId == "" then
		expeditionId = HttpService:GenerateGUID(false)
		local migrated, saved = pcall(function()
			return checkpointStore:UpdateAsync(dataKey(userId), function(raw)
				if not Session.IsReady(player) or Session.GetGeneration(player) ~= generation then return nil end
				if typeof(raw) ~= "table" or raw.SessionGeneration ~= generation then return nil end
				local currentId = if typeof(raw.ExpeditionId) == "string" then raw.ExpeditionId else expeditionId
				return {SessionGeneration = generation, CheckpointId = math.clamp(math.floor(tonumber(raw.CheckpointId) or 0), 0, TOTAL_CHECKPOINTS), ExpeditionId = currentId}
			end)
		end)
		if not migrated or typeof(saved) ~= "table" or saved.SessionGeneration ~= generation then
			playerLoadFailed[userId] = true
			player:SetAttribute("CheckpointDataReady", false)
			player:SetAttribute("CheckpointStatus", "Expedition data unavailable. Please rejoin and try again.")
			return
		end
		expeditionId = saved.ExpeditionId
		-- The migration may yield long enough for this lease to be replaced.
		-- Never publish its result into a stale Player session.
		if not Session.IsReady(player) or Session.GetGeneration(player) ~= generation then
			playerLoadFailed[userId] = true
			player:SetAttribute("CheckpointDataReady", false)
			player:SetAttribute("CheckpointStatus", "Profile session lost. Please rejoin and try again.")
			return
		end
	end
	playerCheckpoint[userId] = loadedId
	playerExpeditionId[userId] = expeditionId
	playerGeneration[userId] = generation
	lastCheckpointAt[userId] = os.clock()
	runEligible[userId] = loadedId == 0
	runStartedAt[userId] = nil
	runStartCharacter[userId] = nil
	awaitingRunSpawn[userId] = false
	playerReady[userId] = true
	player:SetAttribute("CheckpointId", loadedId)
	player:SetAttribute("CheckpointName", if loadedId > 0 then DEFINITIONS[loadedId] else "Base Camp")
	player:SetAttribute("RunStarted", false)
	player:SetAttribute("RunStartedAtUnix", nil)
	player:SetAttribute("WindrunnerRunBaselineValid", loadedId == 0 and player:GetAttribute("WindrunnerBootsEquipped") == true)
	player:SetAttribute("CheckpointDataReady", true)
	player:SetAttribute("CheckpointStatus", "Ready")
	if player.Character then task.defer(armRunTimer, player, player.Character) end
end

local function persistCheckpoint(player: Player, targetId: number): (boolean, number?)
	local userId = player.UserId
	if saving[userId] or not isPlayerReady(player) then return false, nil end
	local generation = Session.GetGeneration(player)
	if not generation then return false, nil end
	saving[userId] = true

	local success = false
	local savedId: number? = nil
	for attempt = 1, SAVE_ATTEMPTS do
		local ok, result = pcall(function()
			return checkpointStore:UpdateAsync(dataKey(userId), function(raw)
				if not Session.IsReady(player) or Session.GetGeneration(player) ~= generation then return nil end
				if typeof(raw) ~= "table" or raw.SessionGeneration ~= generation then return nil end
				local current = math.clamp(math.floor(tonumber(raw.CheckpointId) or 0), 0, TOTAL_CHECKPOINTS)
				return {SessionGeneration = generation, CheckpointId = math.max(current, targetId), ExpeditionId = raw.ExpeditionId}
			end)
		end)
		if ok then
			success = true
			if typeof(result) == "table" and result.SessionGeneration == generation then
				savedId = math.clamp(math.floor(tonumber(result.CheckpointId) or 0), 0, TOTAL_CHECKPOINTS)
			end
			break
		end
		warn("MYTHIC SUMMIT: checkpoint save attempt failed for", userId, result)
		task.wait(attempt)
	end

	saving[userId] = nil
	if not Session.IsReady(player) or Session.GetGeneration(player) ~= generation then
		return false, nil
	end
	return success and savedId ~= nil, savedId
end

local function respawnAtCheckpoint(player: Player, character: Model)
	local userId = player.UserId
	while player.Parent == Players and not isPlayerReady(player) and playerLoadFailed[userId] ~= player do
		task.wait(0.1)
	end
	if player.Parent ~= Players or not isPlayerReady(player) then return end

	local id = playerCheckpoint[userId] or 0
	local target = checkpointCFrames[id]
	if not target then return end

	local root = character:WaitForChild("HumanoidRootPart", 10)
	if not root or not root:IsA("BasePart") then return end

	-- CharacterAdded may fire before the model is parented into Workspace, and
	-- Roblox's spawn placement can still run immediately after parenting.
	local workspaceDeadline = os.clock() + 5
	while player.Parent == Players and player.Character == character
		and not character:IsDescendantOf(Workspace) and os.clock() < workspaceDeadline do
		RunService.Heartbeat:Wait()
	end
	if player.Parent ~= Players or player.Character ~= character
		or not character:IsDescendantOf(Workspace) or not isPlayerReady(player) then
		return
	end

	-- Let the default spawn placement settle before applying the saved checkpoint.
	RunService.Heartbeat:Wait()
	if player.Parent == Players and player.Character == character
		and character:IsDescendantOf(Workspace) and isPlayerReady(player) then
		character:PivotTo(target + Vector3.new(0, 4, 0))
	end
end

local function registerCheckpoint(instance: Instance)
	if checkpointConnections[instance] then return end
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

	checkpointConnections[instance] = instance.Touched:Connect(function(hit)
		local character = hit:FindFirstAncestorOfClass("Model")
		local player = character and Players:GetPlayerFromCharacter(character)
		if not player or player.Character ~= character or not isPlayerReady(player) then return end

		local userId = player.UserId
		local now = os.clock()
		if now - (touchDebounce[userId] or 0) < TOUCH_COOLDOWN then return end

		local current = playerCheckpoint[userId] or 0
		if id ~= current + 1 then return end

		-- Touched alone is not proof of a legitimate route traversal: a client
		-- may teleport directly onto a checkpoint. Require a minimum server-timed
		-- interval based on the distance from the previous checkpoint, and verify
		-- the character root is physically close to the checkpoint part.
		local root = character:FindFirstChild("HumanoidRootPart")
		if not root or not root:IsA("BasePart") then return end
		local rootDistance = (root.Position - instance.Position).Magnitude
		if rootDistance > math.max(12, instance.Size.Magnitude / 2 + 6) then return end
		local previousFrame = checkpointCFrames[current]
		local segmentDistance = if previousFrame then (instance.Position - previousFrame.Position).Magnitude else 0
		local requiredTravel = math.clamp(
			segmentDistance / ASSUMED_MAX_ROUTE_SPEED,
			MIN_CHECKPOINT_TRAVEL_SECONDS,
			MAX_CHECKPOINT_TRAVEL_SECONDS
		)
		local elapsed = now - (lastCheckpointAt[userId] or now)
		if elapsed < requiredTravel then
			player:SetAttribute("CheckpointStatus", "Keep following the trail before activating this checkpoint.")
			return
		end

		touchDebounce[userId] = now
		task.spawn(function()
			local saved, persistedId = persistCheckpoint(player, id)
			if not saved or not persistedId or player.Parent ~= Players or not isPlayerReady(player) then
				player:SetAttribute("CheckpointStatus", "Checkpoint save failed. Please retry this checkpoint.")
				return
			end

			-- Apply only after the DataStore confirms the new checkpoint.
			playerCheckpoint[userId] = persistedId
			lastCheckpointAt[userId] = os.clock()
			player:SetAttribute("CheckpointId", persistedId)
			player:SetAttribute("CheckpointName", DEFINITIONS[persistedId] or "Base Camp")
			player:SetAttribute("CheckpointNotice", DEFINITIONS[persistedId] or "Checkpoint saved")
			player:SetAttribute("CheckpointStatus", "Saved")
			if persistedId >= 17 and player:GetAttribute("MythicAudioCue") == nil then
				player:SetAttribute("MythicAudioCue", "SummitApproach")
			end
		end)
	end)
end

function CheckpointService.GetCheckpointId(player: Player): number
	if not isPlayerReady(player) then return 0 end
	return playerCheckpoint[player.UserId] or 0
end

function CheckpointService.GetExpeditionId(player: Player): string?
	if not isPlayerReady(player) then return nil end
	return playerExpeditionId[player.UserId]
end

function CheckpointService.GetLastCheckpointAt(player: Player): number?
	if not isPlayerReady(player) then return nil end
	return lastCheckpointAt[player.UserId]
end

function CheckpointService.GetRunTimeMs(player: Player): number?
	local userId = player.UserId
	if not isPlayerReady(player) or not runEligible[userId]
		or (playerCheckpoint[userId] or 0) < TOTAL_CHECKPOINTS or not runStartedAt[userId]
		or player:GetAttribute("WindrunnerRunBaselineValid") ~= true
		or player:GetAttribute("WindrunnerBootsEquipped") ~= true then
		return nil
	end
	local elapsed = os.clock() - runStartedAt[userId]
	if elapsed < MIN_RECORDED_RUN_SECONDS or elapsed > MAX_RECORDED_RUN_SECONDS then return nil end
	return math.floor(elapsed * 1000)
end

function CheckpointService.ResetAfterSummit(player: Player, expeditionId: string): boolean
	local userId = player.UserId
	if not isPlayerReady(player) or saving[userId] then return false end
	local generation = Session.GetGeneration(player)
	if not generation then return false end
	saving[userId] = true

	local reset = false
	for attempt = 1, SAVE_ATTEMPTS do
		local ok, result = pcall(function()
			return checkpointStore:UpdateAsync(dataKey(userId), function(raw)
				if not Session.IsReady(player) or Session.GetGeneration(player) ~= generation then return nil end
				if typeof(raw) ~= "table" or raw.SessionGeneration ~= generation then return nil end
				local currentCheckpoint = math.clamp(math.floor(tonumber(raw.CheckpointId) or 0), 0, TOTAL_CHECKPOINTS)
				if raw.ExpeditionId == expeditionId and currentCheckpoint >= TOTAL_CHECKPOINTS then
					return {SessionGeneration = generation, CheckpointId = 0, ExpeditionId = HttpService:GenerateGUID(false)}
				end
				-- UpdateAsync may have committed the reset while its response was lost.
				-- Recognize that exact postcondition on retry without resetting a newer run.
				if currentCheckpoint == 0 and typeof(raw.ExpeditionId) == "string"
					and raw.ExpeditionId ~= "" and raw.ExpeditionId ~= expeditionId then
					return raw
				end
				return nil
			end)
		end)
		if ok and typeof(result) == "table" and result.SessionGeneration == generation and result.CheckpointId == 0 and typeof(result.ExpeditionId) == "string" then
			playerExpeditionId[userId] = result.ExpeditionId
			reset = true
			break
		end
		warn("MYTHIC SUMMIT: checkpoint reset attempt failed for", userId, result)
		task.wait(attempt)
	end

	saving[userId] = nil
	if not reset or player.Parent ~= Players or not isPlayerReady(player)
		or Session.GetGeneration(player) ~= generation then
		return false
	end

	playerCheckpoint[userId] = 0
	lastCheckpointAt[userId] = os.clock()
	runEligible[userId] = true
	runStartedAt[userId] = nil
	runStartCharacter[userId] = nil
	awaitingRunSpawn[userId] = true
	player:SetAttribute("CheckpointId", 0)
	player:SetAttribute("CheckpointName", "Base Camp")
	player:SetAttribute("CheckpointNotice", "New expedition ready")
	player:SetAttribute("CheckpointStatus", "Ready")
	player:SetAttribute("RunStarted", false)
	player:SetAttribute("RunStartedAtUnix", nil)
	player:SetAttribute("WindrunnerRunBaselineValid", player:GetAttribute("WindrunnerBootsEquipped") == true)
	player:SetAttribute("MythicAudioCue", nil)
	return true
end

function CheckpointService.Flush(player: Player)
	local userId = player.UserId
	local generation = Session.GetGeneration(player)
	if not generation or playerGeneration[userId] ~= generation then return true end
	while saving[userId] and playerGeneration[userId] == generation do task.wait(0.05) end
	return true
end

function CheckpointService.IsReady(player: Player): boolean
	return isPlayerReady(player)
end

function CheckpointService.Init()
	for _, instance in CollectionService:GetTagged("Checkpoint") do
		registerCheckpoint(instance)
	end
	CollectionService:GetInstanceAddedSignal("Checkpoint"):Connect(registerCheckpoint)
	CollectionService:GetInstanceRemovedSignal("Checkpoint"):Connect(function(instance)
		local connection = checkpointConnections[instance]
		if connection then connection:Disconnect() end
		checkpointConnections[instance] = nil
		if instance:IsA("BasePart") then
			local id = instance:GetAttribute("CheckpointId")
			if typeof(id) == "number" and checkpointParts[id] == instance then
				checkpointParts[id] = nil
				checkpointCFrames[id] = nil
			end
		end
	end)

	local function setupPlayer(player: Player)
		player:SetAttribute("CheckpointDataReady", false)
		player.CharacterAdded:Connect(function(character)
			-- Respawn starts a new traversal attempt; do not let elapsed time from
			-- the previous life satisfy the next checkpoint's travel gate.
			if isPlayerReady(player) then
				lastCheckpointAt[player.UserId] = os.clock()
				if awaitingRunSpawn[player.UserId] then
					awaitingRunSpawn[player.UserId] = false
					runStartedAt[player.UserId] = nil
					runStartCharacter[player.UserId] = nil
				end
			end
			task.spawn(respawnAtCheckpoint, player, character)
			task.spawn(armRunTimer, player, character)
		end)
		task.spawn(loadPlayer, player)
		if player.Character then
			task.spawn(respawnAtCheckpoint, player, player.Character)
		end
	end

	Players.PlayerAdded:Connect(setupPlayer)
	for _, player in Players:GetPlayers() do
		setupPlayer(player)
	end

	Players.PlayerRemoving:Connect(function(player)
		local userId = player.UserId
		local removingGeneration = playerGeneration[userId] or Session.GetGeneration(player)
		task.spawn(function()
			while Session.IsReady(player) do task.wait(0.05) end
			-- Do not let a delayed PlayerRemoving task erase a rapid rejoin's state.
			if not removingGeneration or playerGeneration[userId] ~= removingGeneration then return end
			playerCheckpoint[userId] = nil
			playerExpeditionId[userId] = nil
			playerReady[userId] = nil
			playerGeneration[userId] = nil
			if playerLoadFailed[userId] == player then playerLoadFailed[userId] = nil end
			touchDebounce[userId] = nil
			lastCheckpointAt[userId] = nil
			runEligible[userId] = nil
			runStartedAt[userId] = nil
			runStartCharacter[userId] = nil
			awaitingRunSpawn[userId] = nil
		end)
	end)
end

return CheckpointService
