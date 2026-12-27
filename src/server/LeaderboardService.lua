--!strict
-- Global Top Summits OrderedDataStore writer.
-- Writes are coalesced so rapid summit awards do not permanently lose the latest value.

local DataStoreService = game:GetService("DataStoreService")
local Config = require(script.Parent.Config)

local orderedStore = DataStoreService:GetOrderedDataStore(Config.DataStores.TopSummits)
local LeaderboardService = {}

local lastWrite: {[number]: number} = {}
local pending: {[number]: number} = {}
local scheduled: {[number]: boolean} = {}

local function flush(userId: number)
	scheduled[userId] = nil
	local value = pending[userId]
	if value == nil then return end

	local elapsed = os.clock() - (lastWrite[userId] or 0)
	local waitTime = Config.LeaderboardWriteCooldownSeconds - elapsed
	if waitTime > 0 then
		scheduled[userId] = true
		task.delay(waitTime, function()
			flush(userId)
		end)
		return
	end

	local success, err = pcall(function()
		orderedStore:SetAsync(tostring(userId), value)
	end)

	if success then
		lastWrite[userId] = os.clock()
		-- Do not clear a newer value queued while the write was yielding.
		if pending[userId] == value then
			pending[userId] = nil
		else
			LeaderboardService.SetSummits(userId, pending[userId])
		end
	else
		warn("MYTHIC SUMMIT: leaderboard write failed for", userId, err)
		scheduled[userId] = true
		task.delay(Config.LeaderboardWriteCooldownSeconds, function()
			flush(userId)
		end)
	end
end

function LeaderboardService.SetSummits(userId: number, summits: number): boolean
	if summits < 0 or summits % 1 ~= 0 then return false end
	pending[userId] = summits

	if not scheduled[userId] then
		scheduled[userId] = true
		task.spawn(flush, userId)
	end
	return true
end

return LeaderboardService
