--!strict
local Players = game:GetService("Players")
local DataStoreService = require(script.Parent.LocalTestDataStores)
local Config = require(script.Parent.Config)
local Lease = require(script.Parent.ProfileSessionLease)
local Coordinator = {}
local ready: {[number]: boolean} = {}
local failed: {[number]: boolean} = {}
local generations: {[number]: number} = {}
local flushers: {((Player) -> boolean)} = {}
local flushing: {[number]: boolean} = {}
-- Marks PlayerRemoving synchronously so a same-server rejoin cannot race the flush task.
local departing: {[number]: boolean} = {}
local preparingPlayers: {[Player]: boolean} = {}
local SAME_SERVER_REJOIN_WAIT_SECONDS = 25

type FenceTarget = {
	store: GlobalDataStore,
	keyPrefix: string?,
	keySuffixes: {string}?,
	isCheckpoint: boolean?,
	isConsumableInventory: boolean?,
}

-- Keep each store's real record keys aligned with the services that write them.
-- DonationReceiptService uses 16 deterministic receipt shards plus one aggregate index.
local donationReceiptSuffixes = {
	"_r2_s1", "_r2_s2", "_r2_s3", "_r2_s4",
	"_r2_s5", "_r2_s6", "_r2_s7", "_r2_s8",
	"_r2_s9", "_r2_s10", "_r2_s11", "_r2_s12",
	"_r2_s13", "_r2_s14", "_r2_s15", "_r2_s16",
	"_r2_index",
}
local stores: {FenceTarget} = {
	{store = DataStoreService:GetDataStore(Config.DataStores.PlayerProfiles)},
	{store = DataStoreService:GetDataStore(Config.DataStores.Checkpoints), isCheckpoint = true},
	{store = DataStoreService:GetDataStore(Config.DataStores.AuraProfiles)},
	{store = DataStoreService:GetDataStore(Config.DataStores.MemoryFragments)},
	{store = DataStoreService:GetDataStore(Config.DataStores.SummitMemories)},
	{store = DataStoreService:GetDataStore(Config.DataStores.Regions)},
	{store = DataStoreService:GetDataStore(Config.DataStores.ConsumableInventory), isConsumableInventory = true},
}

-- Donation receipts cannot be processed while the server-side allowlist is empty.
-- Avoid 17 extra join-time writes in that configuration. As soon as any donation
-- product is enabled, all receipt shards and the aggregate index are fenced before
-- the player is marked ready, preserving stale-session rejection.
local donationProductsEnabled = false
for _, enabled in Config.DonationProducts do
	if enabled == true then
		donationProductsEnabled = true
		break
	end
end
if donationProductsEnabled then
	table.insert(stores, {
		store = DataStoreService:GetDataStore(Config.DataStores.DonationReceipts),
		keyPrefix = "user_",
		keySuffixes = donationReceiptSuffixes,
	})
end

local function fenceStore(store: GlobalDataStore, key: string, generation: number, isCheckpoint: boolean, isConsumableInventory: boolean): boolean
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
				if isConsumableInventory then
					if payload.SchemaVersion == nil then payload.SchemaVersion = 1 end
					if payload.Balances == nil then payload.Balances = {} end
					if payload.Receipts == nil then payload.Receipts = {} end
					if payload.UseReceipts == nil then payload.UseReceipts = {} end
					if payload.PendingEffects == nil then payload.PendingEffects = {} end
				end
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
	ready[userId] = nil
	generations[userId] = nil
	player:SetAttribute("ProfileSessionReady", false)
	player:SetAttribute("ProfileSessionUnavailable", true)
	warn("MYTHIC SUMMIT: profile session preparation failed", userId, reason)
	-- Preparation has not published a ready profile, so releasing this partial
	-- lease is safe. Do not leave a connected player in a permanently unusable server.
	Lease.Release(player)
	if player.Parent == Players then
		player:Kick("Your saved data could not be loaded safely. Please rejoin.")
	end
end

local function preparePlayer(player: Player)
	local userId = player.UserId
	player:SetAttribute("ProfileSessionReady", false)
	player:SetAttribute("ProfileSessionUnavailable", false)

	-- A PlayerRemoving flush from the previous Player instance must finish
	-- before this server can acquire/reuse the same user's local lease.
	local rejoinDeadline = os.clock() + SAME_SERVER_REJOIN_WAIT_SECONDS
	while player.Parent == Players and departing[userId] and os.clock() < rejoinDeadline do
		task.wait(0.05)
	end
	if player.Parent ~= Players then return end
	if departing[userId] then
		failed[userId] = true
		player:SetAttribute("ProfileSessionUnavailable", true)
		warn("MYTHIC SUMMIT: same-server rejoin blocked because previous profile flush did not finish", userId)
		player:Kick("Your previous session is still saving. Please rejoin in a moment.")
		return
	end

	-- Clear terminal state left by an earlier Player instance before waiting
	-- for this instance's new preparation result.
	ready[userId] = nil
	failed[userId] = nil
	generations[userId] = nil
	local acquired, generation = Lease.Acquire(player)
	if not acquired or not generation then
		failed[userId] = true
		player:SetAttribute("ProfileSessionUnavailable", true)
		warn("MYTHIC SUMMIT: profile session lease could not be acquired", userId)
		player:Kick("Your saved data is temporarily busy on another server. Please rejoin shortly.")
		return
	end
	for _, target in stores do
		if player.Parent ~= Players or not Lease.IsActive(player) then
			failPreparation(player, userId, "player left or lease expired during store fencing")
			return
		end
		local suffixes = target.keySuffixes or {""}
		for _, suffix in suffixes do
			local key = (target.keyPrefix or "") .. tostring(userId) .. suffix
			if not fenceStore(target.store, key, generation, target.isCheckpoint == true, target.isConsumableInventory == true) then
				failPreparation(player, userId, "store fencing failed for key " .. key)
				return
			end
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
	-- Readiness belongs to this Player instance. A prior Player with the same
	-- UserId may still have a true entry while its removal flush is finishing.
	while player.Parent == Players
		and player:GetAttribute("ProfileSessionReady") ~= true
		and player:GetAttribute("ProfileSessionUnavailable") ~= true do
		task.wait(0.1)
	end
	return player.Parent == Players
		and player:GetAttribute("ProfileSessionReady") == true
		and Coordinator.IsReady(player)
end

function Coordinator.RegisterFlush(callback: (Player) -> boolean)
	table.insert(flushers, callback)
end

local DUPLICATE_FLUSH_WAIT_SECONDS = 20
local PLAYER_FLUSH_DEADLINE_SECONDS = 22
local SHUTDOWN_DEADLINE_SECONDS = 25

local function flushAndRelease(player: Player)
	local userId = player.UserId
	-- PlayerRemoving and BindToClose can overlap. Only one path may flush/release.
	if flushing[userId] then
		local waitUntil = os.clock() + DUPLICATE_FLUSH_WAIT_SECONDS
		while flushing[userId] and os.clock() < waitUntil do task.wait(0.05) end
		if flushing[userId] then
			warn("MYTHIC SUMMIT: duplicate flush wait expired; existing flush retains lease", userId)
		end
		return
	end

	flushing[userId] = true
	local function finishFlush()
		flushing[userId] = nil
		departing[userId] = nil
	end
	local function abandon(reason: string)
		warn("MYTHIC SUMMIT: " .. reason .. "; profile lease will expire without renewal", userId)
		Lease.Abandon(player)
		ready[userId] = nil
		failed[userId] = true
		generations[userId] = nil
		finishFlush()
	end

	if not ready[userId] or not Lease.IsActive(player) then
		abandon("profile session unavailable during flush")
		return
	end

	-- Start every registered flush barrier before waiting. A failed service must
	-- not prevent independent services from persisting their own snapshots.
	-- All callbacks share one deadline; any failure still retains safe lease recovery.
	local deadline = os.clock() + PLAYER_FLUSH_DEADLINE_SECONDS
	local pending = 0
	local failures = 0
	for _, callback in flushers do
		pending += 1
		local flushCallback = callback
		task.spawn(function()
			local callbackOk, callbackResult = pcall(flushCallback, player)
			if not callbackOk or callbackResult ~= true then
				failures += 1
				warn("MYTHIC SUMMIT: an individual profile flush callback failed", userId, callbackResult)
			end
			pending -= 1
		end)
	end
	while pending > 0 and os.clock() < deadline do task.wait(0.05) end
	if pending > 0 then
		abandon("player flush deadline exceeded")
		return
	end
	if failures > 0 then
		abandon("one or more profile flush callbacks failed")
		return
	end

	if not Lease.IsActive(player) then
		abandon("profile lease lost during flush")
		return
	end

	local released = Lease.Release(player)
	if not released then
		warn("MYTHIC SUMMIT: session lease release failed; expiry will recover ownership", userId)
	end
	ready[userId] = nil
	failed[userId] = nil
	generations[userId] = nil
	finishFlush()
end
local function schedulePlayerCleanup(player: Player)
	local userId = player.UserId
	-- Set synchronously so a same-server rejoin and BindToClose both observe
	-- cleanup even before the asynchronous flush/preparation barrier starts.
	departing[userId] = true
	if preparingPlayers[player] then
		task.spawn(function()
			while preparingPlayers[player] do task.wait(0.05) end
			if ready[userId] then
				flushAndRelease(player)
			else
				if Lease.IsActive(player) then Lease.Release(player) end
				departing[userId] = nil
			end
		end)
	else
		task.spawn(flushAndRelease, player)
	end
end

function Coordinator.Init()
	local function setup(player: Player)
		if preparingPlayers[player] then return end
		preparingPlayers[player] = true
		task.spawn(function()
			local ok, err = pcall(preparePlayer, player)
			preparingPlayers[player] = nil
			if not ok then
				local userId = player.UserId
				warn("MYTHIC SUMMIT: unexpected profile preparation error", userId, err)
				if ready[userId] then
					-- Preserve readiness until PlayerRemoving runs the normal flush barrier.
					-- Clearing it here would make every service flush reject its own writes.
					if player.Parent == Players then
						player:Kick("Your saved data could not be loaded safely. Please rejoin.")
					end
				else
					-- No player service may write before readiness is published.
					Lease.Release(player)
					ready[userId] = nil
					generations[userId] = nil
					failed[userId] = true
					player:SetAttribute("ProfileSessionReady", false)
					player:SetAttribute("ProfileSessionUnavailable", true)
					if player.Parent == Players then
						player:Kick("Your saved data could not be loaded safely. Please rejoin.")
					end
				end
			end
		end)
	end
	Players.PlayerAdded:Connect(setup)
	for _, player in Players:GetPlayers() do setup(player) end
	Players.PlayerRemoving:Connect(schedulePlayerCleanup)
	game:BindToClose(function()
		local players = Players:GetPlayers()
		for _, player in players do
			schedulePlayerCleanup(player)
		end
		local deadline = os.clock() + SHUTDOWN_DEADLINE_SECONDS
		while os.clock() < deadline do
			-- Track both active flushes and departed players whose preparation
			-- cleanup has not yet reached the flush stage.
			if next(flushing) == nil and next(departing) == nil then return end
			task.wait(0.05)
		end
		for userId in flushing do
			warn("MYTHIC SUMMIT: shutdown deadline reached; active lease will expire safely", userId)
		end
		for userId in departing do
			warn("MYTHIC SUMMIT: shutdown deadline reached while departure cleanup was pending", userId)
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
					player:Kick("Your saved-data session was interrupted. Please rejoin.")
				end
			end
		end
	end)
end

return Coordinator
