--!strict
-- Cross-server profile lease primitive used by ProfileSessionCoordinator.
-- Player services must validate their SessionGeneration in every UpdateAsync mutation.
local DataStoreService = require(script.Parent.LocalTestDataStores)
local HttpService = game:GetService("HttpService")

local Config = require(script.Parent.Config)
local store = DataStoreService:GetDataStore(Config.DataStores.ProfileSessions)
local ProfileSessionLease = {}

local LEASE_SECONDS = 180
local RENEW_INTERVAL_SECONDS = 45
local ACQUIRE_ATTEMPTS = 3

type Session = {
 Token: string,
 Generation: number,
 ExpiresAt: number,
 Active: boolean,
 Lost: boolean,
 Renewing: boolean,
}
local sessions: {[number]: Session} = {}

local function keyFor(userId: number): string
 return "user_" .. tostring(userId)
end

local function leaseMatches(raw: any, session: Session): boolean
 return typeof(raw) == "table"
  and raw.Version == 1
  and raw.Token == session.Token
  and raw.Generation == session.Generation
end

local function markLost(userId: number, session: Session, reason: any)
 if sessions[userId] ~= session or not session.Active then return end
 session.Active = false
 session.Lost = true
 warn("MYTHIC SUMMIT: profile session lease lost for", userId, reason)
end

local function renew(userId: number, session: Session): boolean
 if sessions[userId] ~= session or not session.Active then return false end
 for attempt = 1, 3 do
  if sessions[userId] ~= session or not session.Active then return false end
  local ok, result = pcall(function()
   return store:UpdateAsync(keyFor(userId), function(raw)
    -- A renewal request may still be yielding when a flush abandons this
    -- session. Recheck local ownership inside the atomic callback so an
    -- in-flight renewal cannot extend an abandoned lease.
    if sessions[userId] ~= session or not session.Active then return nil end
    if not leaseMatches(raw, session) then return nil end
    local renewedAt = os.time()
    if typeof(raw.ExpiresAt) ~= "number" or raw.ExpiresAt <= renewedAt then return nil end
    return {
     Version = 1,
     Generation = session.Generation,
     Token = session.Token,
     JobId = game.JobId,
     PlaceId = game.PlaceId,
     ExpiresAt = renewedAt + LEASE_SECONDS,
    }
   end)
  end)
  if ok then
   local checkedAt = os.time()
   if sessions[userId] ~= session or not session.Active
    or not leaseMatches(result, session)
    or typeof(result.ExpiresAt) ~= "number"
    or result.ExpiresAt <= checkedAt then
    markLost(userId, session, "Lease ownership check failed during renewal")
    return false
   end
   session.ExpiresAt = result.ExpiresAt
   return true
  end
  warn("MYTHIC SUMMIT: transient profile lease renewal error", userId, attempt, result)
  if attempt < 3 then task.wait(attempt * 2) end
 end
 markLost(userId, session, "Lease renewal failed after three transient-error attempts")
 return false
end

local function startRenewal(userId: number, session: Session)
 if session.Renewing then return end
 session.Renewing = true
 task.spawn(function()
  while sessions[userId] == session and session.Active do
   task.wait(RENEW_INTERVAL_SECONDS)
   if sessions[userId] ~= session or not session.Active then break end
   renew(userId, session)
  end
  session.Renewing = false
 end)
end

function ProfileSessionLease.Acquire(player: Player): (boolean, number?)
 local userId = player.UserId
 if sessions[userId] and sessions[userId].Active then
  return true, sessions[userId].Generation
 end
 local token = HttpService:GenerateGUID(false)
 local now = os.time()
 local claimed = false
 local generation: number? = nil

 for attempt = 1, ACQUIRE_ATTEMPTS do
  claimed = false
  generation = nil
  local ok, result = pcall(function()
   return store:UpdateAsync(keyFor(userId), function(raw)
    -- Evaluate lease expiry inside the atomic callback, not before a
    -- potentially delayed/retried UpdateAsync operation.
    local acquiredAt = os.time()
    local nextGeneration = 1
    if raw ~= nil then
     if typeof(raw) ~= "table" or raw.Version ~= 1
      or typeof(raw.Generation) ~= "number"
      or typeof(raw.ExpiresAt) ~= "number" then
      return nil
     end
     if raw.ExpiresAt > acquiredAt then return nil end
     nextGeneration = math.max(0, math.floor(raw.Generation)) + 1
    end
    claimed = true
    generation = nextGeneration
    return {
     Version = 1,
     Generation = nextGeneration,
     Token = token,
     JobId = game.JobId,
     PlaceId = game.PlaceId,
     ExpiresAt = acquiredAt + LEASE_SECONDS,
    }
   end)
  end)
  if ok and claimed and typeof(result) == "table"
   and result.Token == token and result.Generation == generation then
   local session: Session = {
    Token = token,
    Generation = generation :: number,
    ExpiresAt = result.ExpiresAt,
    Active = true,
    Lost = false,
    Renewing = false,
   }
   sessions[userId] = session
   startRenewal(userId, session)
   return true, session.Generation
  end
  if not ok then
   warn("MYTHIC SUMMIT: profile lease acquisition failed", userId, attempt, result)
  end
  if attempt < ACQUIRE_ATTEMPTS then task.wait(attempt * 2) end
 end
 return false, nil
end

function ProfileSessionLease.IsActive(player: Player): boolean
 local session = sessions[player.UserId]
 return session ~= nil and session.Active and session.ExpiresAt > os.time()
end

function ProfileSessionLease.GetGeneration(player: Player): number?
 local session = sessions[player.UserId]
 if not session or not session.Active or session.ExpiresAt <= os.time() then return nil end
 return session.Generation
end

function ProfileSessionLease.Release(player: Player): boolean
 local userId = player.UserId
 local session = sessions[userId]
 if not session then return true end
 -- Caller must flush every player-scoped service before calling Release.
 session.Active = false
 local released = false
 local ok, result = pcall(function()
  return store:UpdateAsync(keyFor(userId), function(raw)
   if not leaseMatches(raw, session) then return nil end
   released = true
   return {
    Version = 1,
    Generation = session.Generation,
    Token = "",
    JobId = "",
    PlaceId = 0,
    ExpiresAt = 0,
   }
  end)
 end)
 sessions[userId] = nil
 if not ok then
  warn("MYTHIC SUMMIT: profile lease release failed", userId, result)
  return false
 end
 return released or (typeof(result) == "table" and result.Token == "")
end

function ProfileSessionLease.Abandon(player: Player)
	local userId = player.UserId
	local session = sessions[userId]
	if not session then return end
	-- Stop renewal without releasing the durable lease. It will expire naturally,
	-- allowing another server to take over without risking overlapping writers.
	session.Active = false
	session.Lost = true
	sessions[userId] = nil
end

function ProfileSessionLease.Init()
 -- Lifecycle orchestration is owned by ProfileSessionCoordinator.
end

return ProfileSessionLease
