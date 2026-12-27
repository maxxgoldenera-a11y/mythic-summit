--!strict
-- Voluntary broad-region selection. No GPS or precise location is collected.
local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(script.Parent.Config)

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
	local key = tostring(player.UserId)
	local now = os.time()
	local success, result = pcall(function()
		return store:UpdateAsync(key, function(old)
			old = if typeof(old) == "table" then old else {}
			local changedAt = tonumber(old.ChangedAt) or 0
			if old.RegionId and now - changedAt < Config.RegionChangeCooldownSeconds then
				return old
			end
			return {RegionId=regionId, ChangedAt=now}
		end)
	end)
	if not success then return false, "Region service unavailable" end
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
	Players.PlayerAdded:Connect(function(player)
		local ok, data = pcall(function() return store:GetAsync(tostring(player.UserId)) end)
		if ok and typeof(data) == "table" then
			local region = regions[data.RegionId]
			if region then
				player:SetAttribute("RegionId", data.RegionId)
				player:SetAttribute("RegionLabel", region.Label)
			end
		end
	end)
end

return RegionService
