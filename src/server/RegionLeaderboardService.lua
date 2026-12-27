--!strict
-- Regional summit ranking indexes. Region IDs are allowlisted by RegionService.
local DataStoreService = game:GetService("DataStoreService")
local RegionLeaderboardService = {}
local stores: {[string]: OrderedDataStore} = {}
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
	if not store or total < 0 or total % 1 ~= 0 then return false end
	local ok, err = pcall(function() store:UpdateAsync(tostring(userId), function(old)
		return math.max(0, math.floor(tonumber(old) or 0), total)
	end) end)
	if not ok then warn("MYTHIC SUMMIT: regional ranking write failed", regionId, err) end
	return ok
end
function RegionLeaderboardService.RemoveSummits(userId: number, regionId: string): boolean
	local store = getStore(regionId)
	if not store then return regionId == "GLOBAL" end
	local ok, err = pcall(function()
		store:RemoveAsync(tostring(userId))
	end)
	if not ok then warn("MYTHIC SUMMIT: regional ranking removal failed", regionId, err) end
	return ok
end
function RegionLeaderboardService.GetTop(regionId: string, limit: number?): ({{UserId: number, Summits: number}}?, string?)
	local store = getStore(regionId)
	if not store then return nil, "Unknown region" end
	local ok, result = pcall(function()
		return store:GetSortedAsync(false, math.clamp(math.floor(limit or 10), 1, 50)):GetCurrentPage()
	end)
	if not ok then return nil, "Regional ranking temporarily unavailable" end
	local entries = {}
	for _, item in result do
		local userId, score = tonumber(item.key), tonumber(item.value)
		if userId and score then table.insert(entries, {UserId=userId, Summits=score}) end
	end
	return entries, nil
end
return RegionLeaderboardService
