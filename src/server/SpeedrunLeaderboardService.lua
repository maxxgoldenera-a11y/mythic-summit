--!strict
-- Global Top 100 speedrun projection. PlayerProfiles remains authoritative.
-- Lower positive milliseconds are better; zero is never a leaderboard entry.
-- Writes are coalesced, rate-limited, monotonic, and retried after transient failures.
local DataStoreService = require(script.Parent.LocalTestDataStores)
local Config = require(script.Parent.Config)

local store = DataStoreService:GetOrderedDataStore(Config.DataStores.TopSpeedruns)
local Service = {}
local MAX_TIME_MS = 24 * 60 * 60 * 1000
local lastWrite: {[number]: number} = {}
local pending: {[number]: number} = {}
local scheduled: {[number]: boolean} = {}

local function scheduleFlush(userId: number, delaySeconds: number?)
	if scheduled[userId] then return end
	scheduled[userId] = true
	task.delay(delaySeconds or 0, function()
		scheduled[userId] = nil
		local value = pending[userId]
		if value == nil then return end

		local waitTime = Config.LeaderboardWriteCooldownSeconds - (os.clock() - (lastWrite[userId] or 0))
		if waitTime > 0 then
			scheduleFlush(userId, waitTime)
			return
		end

		local ok, err = pcall(function()
			store:UpdateAsync(tostring(userId), function(old)
				local previous = tonumber(old)
				if previous and previous > 0 then
					return math.min(math.floor(previous), value)
				end
				return value
			end)
		end)
		if not ok then
			warn("MYTHIC SUMMIT: speedrun leaderboard write failed; retry queued", userId, err)
			scheduleFlush(userId, Config.LeaderboardWriteCooldownSeconds)
			return
		end

		lastWrite[userId] = os.clock()
		-- A faster PB may have arrived while UpdateAsync yielded. Never discard it.
		if pending[userId] == value then
			pending[userId] = nil
		else
			scheduleFlush(userId, Config.LeaderboardWriteCooldownSeconds)
		end
	end)
end

function Service.SetBestTimeMs(userId: number, timeMs: number): boolean
	if Config.SpeedrunLeaderboardEnabled ~= true then return false end
	if typeof(userId) ~= "number" or userId <= 0 or userId >= math.huge
		or userId ~= userId or userId % 1 ~= 0
		or typeof(timeMs) ~= "number" or timeMs ~= timeMs or timeMs < 30000
		or timeMs > MAX_TIME_MS or timeMs % 1 ~= 0 then
		return false
	end
	pending[userId] = math.min(pending[userId] or timeMs, timeMs)
	scheduleFlush(userId)
	return true
end

function Service.GetTop(limit: number?): ({{UserId: number, BestTimeMs: number}}?, string?)
	if Config.SpeedrunLeaderboardEnabled ~= true then
		return nil, "Ranked speedruns are disabled until route-integrity validation passes"
	end
	local pageSize = math.clamp(math.floor(limit or 100), 1, 100)
	local ok, page = pcall(function()
		return store:GetSortedAsync(true, pageSize):GetCurrentPage()
	end)
	if not ok then
		warn("MYTHIC SUMMIT: speedrun leaderboard read failed", page)
		return nil, "Speedrun leaderboard temporarily unavailable"
	end
	local entries = {}
	for _, item in page do
		local userId, timeMs = tonumber(item.key), tonumber(item.value)
		if userId and userId > 0 and userId % 1 == 0 and timeMs and timeMs >= 30000 and timeMs <= MAX_TIME_MS then
			table.insert(entries, {UserId = userId, BestTimeMs = math.floor(timeMs)})
		end
	end
	return entries, nil
end

return Service
