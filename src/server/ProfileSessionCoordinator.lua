--!strict
local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local Config = require(script.Parent.Config)
local Lease = require(script.Parent.ProfileSessionLease)
local Coordinator = {}
local ready: {[number]: boolean} = {}
local failed: {[number]: boolean} = {}
local generations: {[number]: number} = {}
local flushers: {((Player) -> boolean)} = {}
local flushing: {[number]: boolean} = {}

type FenceTarget = {
	store: GlobalDataStore,
	keyPrefix: string?,
	isCheckpoint: boolean?,
}

-- Keep each store's real record key aligned with the service that writes it.
-- DonationReceiptService deliberately namespaces ledger keys with "user_".
local stores: {FenceTarget} = {
	{store = DataStoreService:GetDataStore(Config.DataStores.PlayerProfiles)},
	{store = DataStoreService:GetDataStore(Config.DataStores.Checkpoints), isCheckpoint = true},
	{store = DataStoreService:GetDataStore(Config.DataStores.AuraProfiles)},
	{store = DataStoreService:GetDataStore(Config.DataStores.MemoryFragments)},
	{store = DataStoreService:GetDataStore(Config.DataStores.Regions)},
	{store = DataStoreService:GetDataStore(Config.DataStores.DonationReceipts), keyPrefix = "user_"},
}

local function fenceStore(store: GlobalDataStore, key: string, generation: number, isCheckpoint: boolean): boolean
	for attempt = 1, 3 do
		local ok, result = pcall(function()
			return store:UpdateAsync(key, function(raw)
				local currentGeneration = 0
				local payload = raw
				if isCheckpoint and typeof(raw) == "number" then
					payload = {CheckpointId = math.clamp(math.floor(raw), 0, 18)}
				elseif typeof(raw) == "table" then
					currentGeneration = if typeof(raw.SessionGeneration) == "number" then raw.SessionGeneration else 0
				elseif raw ~= nil then
					return nil
				end
				if currentGeneration > generation then return nil end
				if typeof(payload) ~= "table" then payload = {} else payload = table.clone(payload) end
				payload.SessionGeneration = generation
				return payload
			end)
		end)
		if ok then
			if typeof(result) == "table" and result.SessionGeneration == generation then return true end
			warn("MYTHIC SUMMIT: profile store rejected stale fencing generation", key, generation)
			return false
		end
		warn("MYTHIC SUMMIT: profile store fencing attempt failed", key, attempt, result)
		if attempt < 3 then task.wait(attempt * 2) end
	end
	return false
end

local function failPreparation(player: Player, userId: number, reason: string)
	failed[userId] = true
	player:SetAttribute("ProfileSessionUnavailable", true)
	warn("MYTHIC SUMMIT: profile session preparation failed", userId, reason)
	-- No player services have loaded yet, so releasing this partially prepared lease is safe.
	Lease.Release(player)
end

local function preparePlayer(player: Player)
	local userId = player.UserId
	player:SetAttribute("ProfileSessionReady", false)
	player:SetAttribute("ProfileSessionUnavailable", false)
	-- A fast rejoin in the same server must not reuse a session that the
	-- previous Player instance is still flushing and releasing.
	local deadline = os.clock() + 25
	while flushing[userId] and player.Parent == Players and os.clock() < deadline do
		task.wait(0.05)
	end
	if player.Parent ~= Players then return end
	if flushing[userId] then
		failed[userId] = true
		player:SetAttribute("ProfileSessionUnavailable", true)
		warn("MYTHIC SUMMIT: previous player session did not finish flushing before rejoin", userId)
		return
	end
	ready[userId] = nil
	failed[userId] = nil
	generations[userId] = nil
	local acquired, generation = Lease.Acquire(player)
	if not acquired or not generation then
		failed[userId] = true
		player:SetAttribute("ProfileSessionUnavailable", true)
		warn("MYTHIC SUMMIT: profile session lease could not be acquired", userId)
		return
	end
	for _, target in stores do
		if player.Parent ~= Players or not Lease.IsActive(player) then
			failPreparation(player, userId, "player left or lease expired during store fencing")
			return
		end
		local key = (target.keyPrefix or "") .. tostring(userId)
		if not fenceStore(target.store, key, generation, target.isCheckpoint == true) then
			failPreparation(player, userId, "store fencing failed for key " .. key)
			return
		end
	end
	if player.Parent ~= Players or not Lease.IsActive(player) then
		failPreparation(player, userId, "lease expired after store fencing")
		return
	end
	generations[userId] = generation
	ready[userId] = true
	player:SetAttribute("ProfileSessionGeneration", generation)
	player:SetAttribute("ProfileSessionReady", true)
end

function Coordinator.IsReady(player: Player): boolean
	return ready[player.UserId] == true and Lease.IsActive(player) and player:GetAttribute("ProfileSessionReady") == true
end

function Coordinator.GetGeneration(player: Player): number?
	if not Coordinator.IsReady(player) then return nil end
	return generations[player.UserId]
end

function Coordinator.WaitForReady(player: Player): boolean
	while player.Parent == Players and not ready[player.UserId] and not failed[player.UserId] do task.wait(0.1) end
	return player.Parent == Players and Coordinator.IsReady(player)
end

function Coordinator.RegisterFlush(callback: (Player) -> boolean)
	table.insert(flushers, callback)
end

local function clearSessionState(userId: number)
	ready[userId] = nil
	failed[userId] = true
	generations[userId] = nil
end

local function flushAndRelease(player: Player)
	local userId = player.UserId
	-- PlayerRemoving and BindToClose may overlap. Wait for the first flush,
	-- but never let a duplicate shutdown path wait beyond the close budget.
	if flushing[userId] then
		local deadline = os.clock() + 20
		while flushing[userId] and os.clock() < deadline do task.wait(0.05) end
		if flushing[userId] then
			warn("MYTHIC SUMMIT: duplicate flush wait reached shutdown deadline", userId)
		end
		return
	end

	flushing[userId] = true
	local ok, err = pcall(function()
		if not ready[userId] or not Lease.IsActive(player) then
			Lease.Abandon(player)
			clearSessionState(userId)
			return
		end

		for _, callback in flushers do
			local callbackOk, result = pcall(callback, player)
			if not callbackOk or result ~= true then
				warn("MYTHIC SUMMIT: player flush failed; lease will expire without renewal", userId, result)
				Lease.Abandon(player)
				clearSessionState(userId)
				return
			end
		end

		if not Lease.IsActive(player) then
			Lease.Abandon(player)
			clearSessionState(userId)
			return
		end

		local released = Lease.Release(player)
		if not released then
			warn("MYTHIC SUMMIT: session lease release failed; expiry will recover ownership", userId)
		end
		ready[userId] = nil
		failed[userId] = nil
		generations[userId] = nil
	end)

	-- Always clear the in-memory guard, even if a future service callback or
	-- lease operation unexpectedly throws.
	flushing[userId] = nil
	if not ok then
		warn("MYTHIC SUMMIT: unexpected player flush error; abandoning lease", userId, err)
		Lease.Abandon(player)
		clearSessionState(userId)
	end
end

function Coordinator.Init()
	local function setup(player: Player) task.spawn(preparePlayer, player) end
	Players.PlayerAdded:Connect(setup)
	for _, player in Players:GetPlayers() do setup(player) end
	Players.PlayerRemoving:Connect(function(player)
		task.spawn(flushAndRelease, player)
	end)
	game:BindToClose(function()
		local pendingCount = 0
		for _, player in Players:GetPlayers() do
			pendingCount += 1
			task.spawn(function()
				flushAndRelease(player)
				pendingCount -= 1
			end)
		end
		local deadline = os.clock() + 25
		while pendingCount > 0 and os.clock() < deadline do task.wait(0.1) end
		if pendingCount > 0 then
			warn("MYTHIC SUMMIT: shutdown flush deadline reached with players still pending", pendingCount)
		end
	end)
	task.spawn(function()
		while true do
			task.wait(2)
			for _, player in Players:GetPlayers() do
				if ready[player.UserId] and not Lease.IsActive(player) then
					ready[player.UserId] = nil
					failed[player.UserId] = true
					player:SetAttribute("ProfileSessionReady", false)
					player:SetAttribute("ProfileSessionUnavailable", true)
				end
			end
		end
	end)
end

return Coordinator
