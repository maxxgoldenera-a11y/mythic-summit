--!strict
-- Server-authoritative collection of the six optional Memory Fragments.
-- Place tagged fragment Parts with a ProximityPrompt in the world.
local Players = game:GetService("Players")
local DataStoreService = require(script.Parent.LocalTestDataStores)
local CollectionService = game:GetService("CollectionService")

local Config = require(script.Parent.Config)
local Session = require(script.Parent.ProfileSessionCoordinator)
local AuraService = require(script.Parent.AuraService)

type StoryProfile = {
	Collected: {[string]: boolean},
	EpilogueCompleted: boolean,
	SessionGeneration: number,
}

local Service = {}
local store = DataStoreService:GetDataStore(Config.DataStores.MemoryFragments)
local profiles: {[number]: StoryProfile} = {}
local loaded: {[number]: boolean} = {}
local busy: {[number]: boolean} = {}
local busyGeneration: {[number]: number} = {}
local connections: {[Instance]: RBXScriptConnection} = {}
type StoryMutator = (StoryProfile) -> ()

local FRAGMENTS: {[string]: boolean} = {
	whispering_forest = true,
	azure_falls = true,
	forgotten_ridge = true,
	frozen_reverie = true,
	heavens_edge = true,
	celestial_summit = true,
}
local FRAGMENT_COUNT = 6

local function newProfile(): StoryProfile
	return {Collected = {}, EpilogueCompleted = false, SessionGeneration = 0}
end

local function hasCurrentProfile(player: Player): boolean
	local profile = profiles[player.UserId]
	local generation = Session.GetGeneration(player)
	return loaded[player.UserId] == true and generation ~= nil
		and profile ~= nil and profile.SessionGeneration == generation
end

local function sanitize(raw: any): StoryProfile
	local profile = newProfile()
	if typeof(raw) ~= "table" then return profile end
	if typeof(raw.Collected) == "table" then
		for id, collected in raw.Collected do
			if typeof(id) == "string" and FRAGMENTS[id] and collected == true then
				profile.Collected[id] = true
			end
		end
	end
	profile.EpilogueCompleted = raw.EpilogueCompleted == true
	if typeof(raw.SessionGeneration) == "number" then profile.SessionGeneration = raw.SessionGeneration end
	return profile
end

local function countCollected(profile: StoryProfile): number
	local count = 0
	for _ in profile.Collected do count += 1 end
	return count
end

local function publish(player: Player)
	local profile = profiles[player.UserId]
	if not profile or not hasCurrentProfile(player) then return end
	local count = countCollected(profile)
	player:SetAttribute("MemoryFragmentsCollected", count)
	player:SetAttribute("MemoryFragmentsTotal", FRAGMENT_COUNT)
	for fragmentId in FRAGMENTS do
		player:SetAttribute("MemoryFragment_" .. fragmentId, profile.Collected[fragmentId] == true)
	end
	player:SetAttribute("LonelySoulEpilogueUnlocked", count == FRAGMENT_COUNT)
	player:SetAttribute("LonelySoulEpilogueCompleted", profile.EpilogueCompleted)
end

local function updateStored(player: Player, transform: StoryMutator): (boolean, StoryProfile?)
	local userId = player.UserId
	local generation = Session.GetGeneration(player)
	if not generation then return false, nil end
	local ok, result
	local lastError
	for attempt = 1, 3 do
		ok, result = pcall(function()
			return store:UpdateAsync(tostring(userId), function(raw)
				-- Recheck local lease ownership inside every retry of the atomic mutation.
				if not Session.IsReady(player) or Session.GetGeneration(player) ~= generation then return nil end
				if typeof(raw) ~= "table" or raw.SessionGeneration ~= generation then return nil end
				local profile = sanitize(raw)
				transform(profile)
				profile.SessionGeneration = generation
				return profile
			end)
		end)
		if ok and typeof(result) == "table" and result.SessionGeneration == generation then
			-- The durable write may finish just as the lease is lost; do not let
			-- the stale server publish that result into its local player state.
			if not Session.IsReady(player) or Session.GetGeneration(player) ~= generation then
				return false, nil
			end
			return true, sanitize(result)
		end
		lastError = result
		warn("MYTHIC SUMMIT: Memory Fragment save attempt failed", userId, attempt, result)
		if attempt < 3 then task.wait(2 ^ attempt) end
	end
	warn("MYTHIC SUMMIT: Memory Fragment save failed after retries", userId, lastError)
	return false, nil
end

local function loadPlayer(player: Player)
	if not Session.WaitForReady(player) then
		player:SetAttribute("MemoryFragmentDataUnavailable", true)
		return
	end
	local generation = Session.GetGeneration(player)
	if not generation then return end
	local ok, raw
	local lastError
	for attempt = 1, 3 do
		ok, raw = pcall(function()
			return store:GetAsync(tostring(player.UserId))
		end)
		if ok then break end
		lastError = raw
		warn("MYTHIC SUMMIT: Memory Fragment load attempt failed", player.UserId, attempt, raw)
		if attempt < 3 then task.wait(2 ^ attempt) end
	end
	if not ok then
		player:SetAttribute("MemoryFragmentDataUnavailable", true)
		warn("MYTHIC SUMMIT: Memory Fragment profile unavailable", player.UserId, lastError)
		return
	end
	if player.Parent ~= Players then return end
	if not Session.IsReady(player) or Session.GetGeneration(player) ~= generation then
		player:SetAttribute("MemoryFragmentDataUnavailable", true)
		return
	end
	if typeof(raw) ~= "table" or raw.SessionGeneration ~= generation then
		player:SetAttribute("MemoryFragmentDataUnavailable", true)
		warn("MYTHIC SUMMIT: Memory Fragment session generation mismatch after fenced load", player.UserId)
		return
	end
	profiles[player.UserId] = sanitize(raw)
	loaded[player.UserId] = true
	player:SetAttribute("MemoryFragmentDataUnavailable", false)
	publish(player)

	-- If the epilogue was completed previously but the Aura save was interrupted,
	-- restore the story reward once AuraService has finished loading this player.
	if profiles[player.UserId].EpilogueCompleted then
		task.spawn(function()
			for _ = 1, 30 do
				if player.Parent ~= Players or not Session.IsReady(player) then return end
				local auraDataUnavailable = player:GetAttribute("AuraDataUnavailable")
				if auraDataUnavailable == false then
					if AuraService.GrantAura(player, "beyond_the_summit") then
						player:SetAttribute("BeyondTheSummitUnlocked", true)
					end
					return
				elseif auraDataUnavailable == true then
					return
				end
				task.wait(1)
			end
		end)
	end
end

local function isNearPrompt(player: Player, part: BasePart, prompt: ProximityPrompt): boolean
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then return false end
	local maxDistance = math.max(0, prompt.MaxActivationDistance) + 3
	return (root.Position - part.Position).Magnitude <= maxDistance
end

local function collectFragment(player: Player, fragmentId: string, part: BasePart, prompt: ProximityPrompt)
	local userId = player.UserId
	local generation = Session.GetGeneration(player)
	if not generation or not hasCurrentProfile(player) or (busy[userId] and busyGeneration[userId] == generation)
		or not Session.IsReady(player) or not FRAGMENTS[fragmentId] then return end
	if not isNearPrompt(player, part, prompt) then return end
	local profile = profiles[userId]
	if not profile or profile.Collected[fragmentId] then return end

	busy[userId] = true
	busyGeneration[userId] = generation
	local operationOk, operationError = pcall(function()
		local saved, updated = updateStored(player, function(stored)
			stored.Collected[fragmentId] = true
		end)
		if saved and updated and player.Parent == Players then
			profiles[userId] = updated
			publish(player)
			player:SetAttribute("MythicAudioCue", "Discovery")
			task.delay(14, function()
				if player.Parent == Players and player:GetAttribute("MythicAudioCue") == "Discovery" then
					player:SetAttribute("MythicAudioCue", if (tonumber(player:GetAttribute("CheckpointId")) or 0) >= 17 then "SummitApproach" else nil)
				end
			end)
		end
	end)
	-- Always release the per-player operation lock, even if an unexpected error occurs.
	if busyGeneration[userId] == generation then
		busy[userId] = nil
		busyGeneration[userId] = nil
	end
	if not operationOk then
		warn("MYTHIC SUMMIT: unexpected Memory Fragment collection error", userId, operationError)
	end
end

local function completeEpilogue(player: Player, part: BasePart, prompt: ProximityPrompt)
	local userId = player.UserId
	local generation = Session.GetGeneration(player)
	if not generation or not hasCurrentProfile(player) or (busy[userId] and busyGeneration[userId] == generation)
		or not Session.IsReady(player) or not isNearPrompt(player, part, prompt) then return end
	local profile = profiles[userId]
	if not profile or countCollected(profile) ~= FRAGMENT_COUNT then return end

	busy[userId] = true
	busyGeneration[userId] = generation
	local operationOk, operationError = pcall(function()
		if not profile.EpilogueCompleted then
			local saved, updated = updateStored(player, function(stored)
				if countCollected(stored) == FRAGMENT_COUNT then
					stored.EpilogueCompleted = true
				end
			end)
			if not saved or not updated or not updated.EpilogueCompleted then return end
			profiles[userId] = updated
		end

		-- Persist story completion before granting its Aura reward. If the reward
		-- save is interrupted, loadPlayer retries the grant on the next session.
		local granted = AuraService.GrantAura(player, "beyond_the_summit")
		if granted then
			profiles[userId].EpilogueCompleted = true
			publish(player)
			player:SetAttribute("BeyondTheSummitUnlocked", true)
		else
			player:SetAttribute("BeyondTheSummitUnlockPending", true)
			task.spawn(function()
				for _ = 1, 30 do
					if player.Parent ~= Players or not Session.IsReady(player) then return end
					local auraDataUnavailable = player:GetAttribute("AuraDataUnavailable")
					if auraDataUnavailable == false then
						local retryOk, retryGranted = pcall(function()
							return AuraService.GrantAura(player, "beyond_the_summit")
						end)
						if retryOk and retryGranted then
							player:SetAttribute("BeyondTheSummitUnlockPending", false)
							player:SetAttribute("BeyondTheSummitUnlocked", true)
						end
						return
					elseif auraDataUnavailable == true then
						return
					end
					task.wait(1)
				end
			end)
		end
	end)

	-- Never leave Flush waiting forever because an unexpected reward error left
	-- this player's Memory Fragment operation marked busy.
	if busyGeneration[userId] == generation then
		busy[userId] = nil
		busyGeneration[userId] = nil
	end
	if not operationOk then
		warn("MYTHIC SUMMIT: unexpected epilogue completion error", userId, operationError)
	end
end

local function register(instance: Instance, tag: string)
	if connections[instance] then return end
	if not instance:IsA("BasePart") then
		warn("MYTHIC SUMMIT: story trigger tag must be on a BasePart:", instance:GetFullName())
		return
	end
	local prompt = instance:FindFirstChildWhichIsA("ProximityPrompt")
	if not prompt then
		warn("MYTHIC SUMMIT: story trigger is missing a ProximityPrompt:", instance:GetFullName())
		return
	end

	if tag == "MemoryFragment" then
		local fragmentId = instance:GetAttribute("FragmentId")
		if typeof(fragmentId) ~= "string" or not FRAGMENTS[fragmentId] then
			warn("MYTHIC SUMMIT: invalid FragmentId on", instance:GetFullName())
			return
		end
		connections[instance] = prompt.Triggered:Connect(function(player)
			collectFragment(player, fragmentId, instance, prompt)
		end)
	else
		connections[instance] = prompt.Triggered:Connect(function(player)
			completeEpilogue(player, instance, prompt)
		end)
	end
end

function Service.Flush(player: Player)
	local generation = Session.GetGeneration(player)
	if not generation or not hasCurrentProfile(player) then return true end
	while generation and busy[player.UserId] and busyGeneration[player.UserId] == generation do
		task.wait(0.05)
	end
	return true
end

function Service.Init()
	for _, tag in {"MemoryFragment", "LonelySoulEpilogue"} do
		for _, instance in CollectionService:GetTagged(tag) do register(instance, tag) end
		CollectionService:GetInstanceAddedSignal(tag):Connect(function(instance)
			register(instance, tag)
		end)
		CollectionService:GetInstanceRemovedSignal(tag):Connect(function(instance)
			local connection = connections[instance]
			if connection then connection:Disconnect() end
			connections[instance] = nil
		end)
	end

	Players.PlayerAdded:Connect(function(player)
		task.spawn(loadPlayer, player)
	end)
	for _, player in Players:GetPlayers() do task.spawn(loadPlayer, player) end
	Players.PlayerRemoving:Connect(function(player)
		local userId = player.UserId
		local removingGeneration = (profiles[userId] and profiles[userId].SessionGeneration) or Session.GetGeneration(player)
		task.spawn(function()
			while Session.IsReady(player) do task.wait(0.05) end
			-- A delayed cleanup from an old Player must not erase a rapid rejoin.
			local current = profiles[userId]
			if removingGeneration and current and current.SessionGeneration == removingGeneration then
				profiles[userId] = nil
				loaded[userId] = nil
			end
			if removingGeneration and busyGeneration[userId] == removingGeneration then
				busy[userId] = nil
				busyGeneration[userId] = nil
			end
		end)
	end)
end

return Service
