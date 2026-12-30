--!strict
-- Voluntary broad-region selection. No GPS or precise location is collected.
local Players = game:GetService("Players")
local DataStoreService = require(script.Parent.LocalTestDataStores)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(script.Parent.Config)
local Session = require(script.Parent.ProfileSessionCoordinator)
local PlayerDataService = require(script.Parent.PlayerDataService)
local RegionLeaderboardService = require(script.Parent.RegionLeaderboardService)

local RegionService = {}
local lastRemoteRequest: {[Player]: number} = {}
local remoteInFlight: {[Player]: boolean} = {}
local REMOTE_COOLDOWN_SECONDS = 2
local store = DataStoreService:GetDataStore(Config.DataStores.Regions)
local regions = {
	["ID"] = {Country="Indonesia", Label="Indonesia"},
	["ID-JB"] = {Country="Indonesia", Province="Jawa Barat", Label="Jawa Barat"},
	["ID-JB-BDG"] = {Country="Indonesia", Province="Jawa Barat", City="Bandung", Label="Bandung"},
	["ID-JK"] = {Country="Indonesia", Province="DKI Jakarta", Label="DKI Jakarta"},
	["ID-JT"] = {Country="Indonesia", Province="Jawa Timur", Label="Jawa Timur"},
	["ID-JT-SBY"] = {Country="Indonesia", Province="Jawa Timur", City="Surabaya", Label="Surabaya"},
	["GLOBAL"] = {Country="Global", Label="Global only"},
}

local function getRemote(): RemoteFunction
	local folder = ReplicatedStorage:FindFirstChild("MythicSummitRemotes") or Instance.new("Folder")
	folder.Name = "MythicSummitRemotes"
	folder.Parent = ReplicatedStorage
	local remote = folder:FindFirstChild("SetRegion") or Instance.new("RemoteFunction")
	remote.Name = "SetRegion"
	remote.Parent = folder
	return remote :: RemoteFunction
end

local function syncRegionalRanking(player: Player, data: any, generation: number): boolean
	if not PlayerDataService.IsLoaded(player) or not Session.IsReady(player) then return false end
	if Session.GetGeneration(player) ~= generation then return false end

	local currentRegionId = data.RegionId
	local profile = PlayerDataService.GetProfile(player)
	if not profile then return false end

	-- OrderedDataStore is a monotonic projection, not the source of truth.
	-- Old-region entries are intentionally retained and filtered by GetTop()
	-- against the authoritative Regions record. This avoids unsafe RemoveAsync
	-- races with delayed callbacks from previous servers.
	if currentRegionId ~= "GLOBAL" then
		if not RegionLeaderboardService.SetSummits(player.UserId, currentRegionId, profile.Summits) then
			return false
		end
	end

	-- The transition marker remains until the new projection is durable.
	-- For GLOBAL, no regional projection is required.
	local previousRegionId = data.PreviousRegionId
	if typeof(previousRegionId) == "string" then
		local ok, result = pcall(function()
			return store:UpdateAsync(tostring(player.UserId), function(old)
				if not Session.IsReady(player) or Session.GetGeneration(player) ~= generation then return nil end
				if typeof(old) ~= "table" or old.SessionGeneration ~= generation
					or old.RegionId ~= currentRegionId or old.PreviousRegionId ~= previousRegionId then
					return nil
				end
				local updated = table.clone(old)
				updated.PreviousRegionId = nil
				return updated
			end)
		end)
		if not ok or typeof(result) ~= "table" or result.SessionGeneration ~= generation
			or result.RegionId ~= currentRegionId or result.PreviousRegionId ~= nil then
			warn("MYTHIC SUMMIT: regional transition marker could not be finalized", player.UserId)
			return false
		end
	end
	return true
end

function RegionService.GetAllowedRegions()
	return regions
end

function RegionService.SetRegion(player: Player, regionId: string): (boolean, string)
	local region = regions[regionId]
	if not region then return false, "Invalid region selection" end
	if not Session.IsReady(player) or not PlayerDataService.IsLoaded(player) then
		return false, "Player data is still loading"
	end
	local generation = Session.GetGeneration(player)
	if not generation then return false, "Profile session unavailable" end
	local key = tostring(player.UserId)
	local now = os.time()
	local success, result = pcall(function()
		return store:UpdateAsync(key, function(old)
			if not Session.IsReady(player) or Session.GetGeneration(player) ~= generation then return nil end
			if typeof(old) ~= "table" or old.SessionGeneration ~= generation then return nil end
			if old.RegionId == regionId then return old end
			if typeof(old.PreviousRegionId) == "string" then return old end
			local changedAt = tonumber(old.ChangedAt) or 0
			if old.RegionId and now - changedAt < Config.RegionChangeCooldownSeconds then
				return old
			end
			return {
				RegionId = regionId,
				PreviousRegionId = old.RegionId,
				ChangedAt = now,
				SessionGeneration = generation,
			}
		end)
	end)
	if not success or typeof(result) ~= "table" or result.SessionGeneration ~= generation then
		return false, "Region service unavailable"
	end
	if result.RegionId ~= regionId then
		if typeof(result.PreviousRegionId) == "string" then
			return false, "Previous region ranking is still syncing. Please retry shortly."
		end
		return false, "Region change is on cooldown"
	end

	player:SetAttribute("RegionId", regionId)
	player:SetAttribute("RegionLabel", region.Label)
	if not syncRegionalRanking(player, result, generation) then
		warn("MYTHIC SUMMIT: region saved; leaderboard transition will retry on next join", player.UserId)
		return true, "Region saved. Leaderboard synchronization is pending."
	end
	return true, "Region preference saved"
end

function RegionService.Init()
	local remote = getRemote()
	remote.OnServerInvoke = function(player, regionId)
		if typeof(regionId) ~= "string" or #regionId > 32 then
			return false, "Invalid region selection"
		end
		local now = os.clock()
		if remoteInFlight[player] then
			return false, "A region update is already in progress"
		end
		if now - (lastRemoteRequest[player] or 0) < REMOTE_COOLDOWN_SECONDS then
			return false, "Please wait before changing region again"
		end
		lastRemoteRequest[player] = now
		remoteInFlight[player] = true
		local ok, changed, message = pcall(RegionService.SetRegion, player, regionId)
		remoteInFlight[player] = nil
		if not ok then
			warn("MYTHIC SUMMIT: SetRegion remote failed", player.UserId, changed)
			return false, "Region service temporarily unavailable"
		end
		return changed, message
	end

	Players.PlayerRemoving:Connect(function(player)
		lastRemoteRequest[player] = nil
		remoteInFlight[player] = nil
	end)

	local function loadRegion(player: Player)
		if not Session.WaitForReady(player) then
			player:SetAttribute("RegionDataUnavailable", true)
			return
		end
		local generation = Session.GetGeneration(player)
		if not generation then return end

		local data = nil
		local loadedSuccessfully = false
		local lastError = nil
		for attempt = 1, 3 do
			local ok, result = pcall(function()
				return store:GetAsync(tostring(player.UserId))
			end)
			if ok then
				data = result
				loadedSuccessfully = true
				break
			end
			lastError = result
			warn("MYTHIC SUMMIT: region preference load attempt failed", player.UserId, attempt, result)
			if attempt < 3 then task.wait(2 ^ attempt) end
		end

		if player.Parent ~= Players or not Session.IsReady(player)
			or Session.GetGeneration(player) ~= generation then return end
		if not loadedSuccessfully or typeof(data) ~= "table" or data.SessionGeneration ~= generation then
			player:SetAttribute("RegionDataUnavailable", true)
			if lastError then warn("MYTHIC SUMMIT: region preference unavailable after retries", player.UserId, lastError) end
			return
		end
		if data.RegionId == nil and data.PreviousRegionId == nil then
			data = {RegionId = "GLOBAL", SessionGeneration = generation}
		end
		local region = regions[data.RegionId]
		if not region then
			player:SetAttribute("RegionDataUnavailable", true)
			return
		end

		player:SetAttribute("RegionDataUnavailable", false)
		player:SetAttribute("RegionId", data.RegionId)
		player:SetAttribute("RegionLabel", region.Label)

		local profileDeadline = os.clock() + 30
		while player.Parent == Players and Session.IsReady(player)
			and Session.GetGeneration(player) == generation
			and not PlayerDataService.IsLoaded(player) and os.clock() < profileDeadline do
			task.wait(0.1)
		end
		if player.Parent ~= Players or not Session.IsReady(player)
			or Session.GetGeneration(player) ~= generation then return end
		if not PlayerDataService.IsLoaded(player) then
			warn("MYTHIC SUMMIT: regional ranking reconciliation deferred; profile is not loaded", player.UserId)
			return
		end
		syncRegionalRanking(player, data, generation)
	end

	Players.PlayerAdded:Connect(function(player)
		task.spawn(loadRegion, player)
	end)
	for _, player in Players:GetPlayers() do
		task.spawn(loadRegion, player)
	end
end

return RegionService
