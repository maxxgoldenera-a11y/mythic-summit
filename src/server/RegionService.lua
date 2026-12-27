--!strict
-- Voluntary broad-region selection. No GPS or precise location is collected.
local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(script.Parent.Config)
local Session = require(script.Parent.ProfileSessionCoordinator)

local RegionService = {}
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

function RegionService.GetAllowedRegions()
	return regions
end

function RegionService.SetRegion(player: Player, regionId: string): (boolean, string)
	local region = regions[regionId]
	if not region then return false, "Invalid region selection" end
	if not Session.IsReady(player) then return false, "Profile session unavailable" end
	local generation = Session.GetGeneration(player)
	if not generation then return false, "Profile session unavailable" end
	local key = tostring(player.UserId)
	local now = os.time()
	local success, result = pcall(function()
		return store:UpdateAsync(key, function(old)
			-- A yielded request may resume after this server has lost its lease.
			if not Session.IsReady(player) or Session.GetGeneration(player) ~= generation then return nil end
			if typeof(old) ~= "table" or old.SessionGeneration ~= generation then return nil end
			local changedAt = tonumber(old.ChangedAt) or 0
			if old.RegionId and now - changedAt < Config.RegionChangeCooldownSeconds then
				return old
			end
			return {RegionId=regionId, ChangedAt=now, SessionGeneration=generation}
		end)
	end)
	if not success or typeof(result) ~= "table" or result.SessionGeneration ~= generation then return false, "Region service unavailable" end
	if result.RegionId ~= regionId then return false, "Region change is on cooldown" end
	player:SetAttribute("RegionId", regionId)
	player:SetAttribute("RegionLabel", region.Label)
	return true, "Region preference saved"
end

function RegionService.Init()
	local remote = getRemote()
	remote.OnServerInvoke = function(player, regionId)
		if typeof(regionId) ~= "string" or #regionId > 32 then return false, "Invalid region selection" end
		return RegionService.SetRegion(player, regionId)
	end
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

		if player.Parent ~= Players or not Session.IsReady(player) then return end
		if not loadedSuccessfully or typeof(data) ~= "table" or data.SessionGeneration ~= generation then
			player:SetAttribute("RegionDataUnavailable", true)
			if lastError then warn("MYTHIC SUMMIT: region preference unavailable after retries", player.UserId, lastError) end
			return
		end
		player:SetAttribute("RegionDataUnavailable", false)
		local region = regions[data.RegionId]
		if region then
			player:SetAttribute("RegionId", data.RegionId)
			player:SetAttribute("RegionLabel", region.Label)
		end
	end
	Players.PlayerAdded:Connect(function(player) task.spawn(loadRegion, player) end)
	for _, player in Players:GetPlayers() do task.spawn(loadRegion, player) end
end

return RegionService
