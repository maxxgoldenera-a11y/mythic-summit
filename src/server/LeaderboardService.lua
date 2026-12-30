--!strict
-- Global Top Summits OrderedDataStore writer.
-- Writes are coalesced so rapid summit awards do not permanently lose the latest value.

local DataStoreService = require(script.Parent.LocalTestDataStores)
local Config = require(script.Parent.Config)

local orderedStore = DataStoreService:GetOrderedDataStore(Config.DataStores.TopSummits)
local LeaderboardService = {}

local function normalizePageSize(limit: number?): number
	if typeof(limit) ~= "number" or limit ~= limit or limit <= -math.huge or limit >= math.huge then
		return 10
	end
	return math.clamp(math.floor(limit), 1, 50)
end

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
		orderedStore:UpdateAsync(tostring(userId), function(old)
			return math.max(0, math.floor(tonumber(old) or 0), value)
		end)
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
	if typeof(userId) ~= "number" or userId <= 0 or userId >= math.huge or userId % 1 ~= 0
		or typeof(summits) ~= "number" or summits ~= summits or summits < 0 or summits >= math.huge or summits % 1 ~= 0 then
		return false
	end
	-- A zero-summit profile should not create a visible empty leaderboard row.
	if summits == 0 then return true end
	-- Never let a delayed stale caller replace a higher value already queued.
	pending[userId] = math.max(pending[userId] or 0, summits)

	if not scheduled[userId] then
		scheduled[userId] = true
		task.spawn(flush, userId)
	end
	return true
end

function LeaderboardService.GetTopSummits(limit: number?): ({{UserId: number, Summits: number}}?, string?)
	local pageSize = normalizePageSize(limit)
	local success, result = pcall(function()
		local pages = orderedStore:GetSortedAsync(false, pageSize)
		return pages:GetCurrentPage()
	end)

	if not success then
		warn("MYTHIC SUMMIT: leaderboard read failed", result)
		return nil, "Leaderboard temporarily unavailable"
	end

	local entries = {}
	for _, entry in result do
		local userId = tonumber(entry.key)
		local score = tonumber(entry.value)
		if userId and userId == userId and userId > 0 and userId <= 2_147_483_647
			and userId < math.huge and userId % 1 == 0
			and score and score == score and score > 0 and score < math.huge and score % 1 == 0 then
			table.insert(entries, {
				UserId = userId,
				Summits = score,
			})
		end
	end
	return entries, nil
end

return LeaderboardService
