--!strict
-- Global Top Summits OrderedDataStore writer.
-- Board display/read UI can be added after the server data pipeline is tested.

local DataStoreService = game:GetService("DataStoreService")
local Config = require(script.Parent.Config)

local orderedStore = DataStoreService:GetOrderedDataStore(Config.DataStores.TopSummits)
local LeaderboardService = {}
local lastWrite: {[number]: number} = {}

function LeaderboardService.SetSummits(userId: number, summits: number): boolean
	if summits < 0 or summits % 1 ~= 0 then return false end

	local now = os.clock()
	local previous = lastWrite[userId] or 0
	if now - previous < Config.LeaderboardWriteCooldownSeconds then
		return true
	end

	local success, err = pcall(function()
		orderedStore:SetAsync(tostring(userId), summits)
	end)
	if not success then
		warn("MYTHIC SUMMIT: leaderboard write failed for", userId, err)
		return false
	end

	lastWrite[userId] = now
	return true
end

return LeaderboardService
