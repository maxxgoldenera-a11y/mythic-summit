--!strict
-- Regional OrderedDataStores are derived indexes only.
-- The Regions DataStore is authoritative for a player's current region.
local DataStoreService = require(script.Parent.LocalTestDataStores)
local Config = require(script.Parent.Config)

local RegionLeaderboardService = {}
local function normalizePageSize(limit: number?): number
	if typeof(limit) ~= "number" or limit ~= limit or limit <= -math.huge or limit >= math.huge then
		return 10
	end
	return math.clamp(math.floor(limit), 1, 50)
end

local stores: {[string]: OrderedDataStore} = {}
local regionStore = DataStoreService:GetDataStore(Config.DataStores.Regions)
local regionReadOptions = Instance.new("DataStoreGetOptions")
regionReadOptions.UseCache = false

local allowed = {
	["ID"]="Indonesia", ["ID-JB"]="Jawa Barat", ["ID-JB-BDG"]="Bandung",
	["ID-JK"]="DKI Jakarta", ["ID-JT"]="Jawa Timur", ["ID-JT-SBY"]="Surabaya",
}

local function getStore(regionId: string): OrderedDataStore?
	if not allowed[regionId] then return nil end
	if not stores[regionId] then
		stores[regionId] = DataStoreService:GetOrderedDataStore("MS_Region_" .. regionId .. "_v1")
	end
	return stores[regionId]
end

function RegionLeaderboardService.SetSummits(userId: number, regionId: string, total: number): boolean
	local store = getStore(regionId)
	if not store or typeof(userId) ~= "number" or userId <= 0 or userId >= math.huge or userId % 1 ~= 0
		or typeof(total) ~= "number" or total ~= total or total < 0 or total >= math.huge or total % 1 ~= 0 then
		return false
	end
	-- Do not create empty rows for players who have not earned a Summit.
	if total == 0 then return true end
	local ok, err = pcall(function()
		store:UpdateAsync(tostring(userId), function(old)
			return math.max(0, math.floor(tonumber(old) or 0), total)
		end)
	end)
	if not ok then warn("MYTHIC SUMMIT: regional ranking write failed", regionId, err) end
	return ok
end

function RegionLeaderboardService.GetTop(regionId: string, limit: number?): ({{UserId: number, Summits: number}}?, string?)
	local orderedStore = getStore(regionId)
	if not orderedStore then return nil, "Unknown region" end

	local ok, page = pcall(function()
		return orderedStore:GetSortedAsync(false, normalizePageSize(limit)):GetCurrentPage()
	end)
	if not ok then return nil, "Regional ranking temporarily unavailable" end

	local entries = {}
	for _, item in page do
		local userId, score = tonumber(item.key), tonumber(item.value)
		if userId and userId == userId and userId > 0 and userId <= 2_147_483_647
			and userId < math.huge and userId % 1 == 0
			and score and score == score and score > 0 and score < math.huge and score % 1 == 0 then
			-- Never trust a regional projection as proof of current membership.
			-- A delayed old-server write may remain in OrderedDataStore; filter it
			-- against the authoritative region preference before displaying it.
			local regionOk, regionData = pcall(function()
				return regionStore:GetAsync(tostring(userId), regionReadOptions)
			end)
			if not regionOk then
				warn("MYTHIC SUMMIT: regional membership verification failed", userId, regionData)
				return nil, "Regional ranking temporarily unavailable"
			end
			if typeof(regionData) == "table" and regionData.RegionId == regionId then
				table.insert(entries, {UserId = userId, Summits = score})
			end
		end
	end
	return entries, nil
end

return RegionLeaderboardService
