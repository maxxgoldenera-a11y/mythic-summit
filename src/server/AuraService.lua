--!strict
-- Persistent Aura inventory, server-side unlock/equip validation, and adaptive visuals.
local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(script.Parent.Config)
local Session = require(script.Parent.ProfileSessionCoordinator)
local AuraConfig = require(script.Parent.AuraConfig)
local AuraPurchaseService = require(script.Parent.AuraPurchaseService)
local AuraEffects = require(script.Parent.AuraEffects)

type AuraProfile = {Owned: {[string]: boolean}, Equipped: string?}

local AuraService = {}
local store = DataStoreService:GetDataStore(Config.DataStores.AuraProfiles)
local profiles: {[number]: AuraProfile} = {}
local loaded: {[number]: boolean} = {}
local saveLocks: {[number]: boolean} = {}
local lastRequest: {[number]: number} = {}
local lastEntitlementRefresh: {[number]: number} = {}
local zoneConnections: {[number]: RBXScriptConnection} = {}
local profileGenerations: {[number]: number} = {}
local characterConnectionOwners: {[number]: Player} = {}
local attributeConnectionOwners: {[number]: Player} = {}
local characterAddedConnections: {[number]: RBXScriptConnection} = {}
local playerAttributeConnections: {[number]: {RBXScriptConnection}} = {}
local boundCharacters = setmetatable({}, {__mode = "k"})
local remote: RemoteFunction
local changed: RemoteEvent
local REQUEST_COOLDOWN = 0.35
local ENTITLEMENT_REFRESH_COOLDOWN = 15

local function newProfile(): AuraProfile
	return {Owned = {}, Equipped = nil}
end

local function hasCurrentProfile(player: Player): boolean
	local generation = Session.GetGeneration(player)
	return loaded[player.UserId] == true and generation ~= nil
		and profileGenerations[player.UserId] == generation and profiles[player.UserId] ~= nil
end

local function sanitize(raw: any): AuraProfile
	local profile = newProfile()
	if typeof(raw) ~= "table" then return profile end
	if typeof(raw.Owned) == "table" then
		for id, owned in raw.Owned do
			if typeof(id) == "string" and owned == true and AuraConfig.Get(id) then
				profile.Owned[id] = true
			end
		end
	end
	if typeof(raw.Equipped) == "string" and AuraConfig.Get(raw.Equipped) then
		profile.Equipped = raw.Equipped
	end
	return profile
end

local function save(player: Player): boolean
	local userId = player.UserId
	while saveLocks[userId] do task.wait(0.05) end
	-- Keep the exact Player instance that requested the write. Looking up by
	-- UserId after a yield could accidentally let a departing session write into
	-- a rapid rejoin's newer generation.
	local profile = profiles[userId]
	if not profile or not Session.IsReady(player) then return false end
	local generation = Session.GetGeneration(player)
	if not generation or profileGenerations[userId] ~= generation then return false end
	saveLocks[userId] = true
	local snapshot = sanitize(profile)
	local ok, result
	for attempt = 1, 3 do
		ok, result = pcall(function()
			return store:UpdateAsync(tostring(userId), function(raw)
				if not Session.IsReady(player) or Session.GetGeneration(player) ~= generation then return nil end
				if typeof(raw) ~= "table" or raw.SessionGeneration ~= generation then return nil end
				local stored = sanitize(raw)
				for auraId, owned in snapshot.Owned do
					if owned then stored.Owned[auraId] = true end
				end
				stored.Equipped = snapshot.Equipped
				stored.SessionGeneration = generation
				return stored
			end)
		end)
		if ok and typeof(result) == "table" and result.SessionGeneration == generation then
			saveLocks[userId] = nil
			-- A committed write is durable, but a lease lost during the yield must
			-- not let this server continue publishing stale Aura state.
			return Session.IsReady(player) and Session.GetGeneration(player) == generation
		end
		warn("MYTHIC SUMMIT: Aura save attempt failed or session fence rejected write", userId, attempt, result)
		if not Session.IsReady(player) or Session.GetGeneration(player) ~= generation then break end
		if attempt < 3 then task.wait(2 ^ attempt) end
	end
	saveLocks[userId] = nil
	return false
end

local function hasAccess(player: Player, definition): boolean
	local profile = profiles[player.UserId]
	if not profile or profileGenerations[player.UserId] ~= Session.GetGeneration(player) then return false end
	if definition.Tier == "Free" then
		return profile.Owned[definition.Id] == true
	end
	if definition.Tier == "Premium" or (definition.Tier == "Mythic" and definition.Acquisition == "MythicPass") then
		return AuraPurchaseService.HasAura(player, definition)
	end
	return profile.Owned[definition.Id] == true
end

local function catalogFor(player: Player)
	local result = {}
	for _, definition in AuraConfig.Auras do
		table.insert(result, {
			Id = definition.Id,
			Name = definition.Name,
			Tier = definition.Tier,
			Acquisition = definition.Acquisition,
			Owned = hasAccess(player, definition),
			Equipped = profiles[player.UserId].Equipped == definition.Id,
			Color = {definition.Color.R, definition.Color.G, definition.Color.B},
			PurchasePassId = if definition.Tier == "Premium" then Config.GamePasses.Aura elseif definition.Acquisition == "MythicPass" then (Config.MythicGamePasses[AuraConfig.MythicPassKeys[definition.Id]] or 0) else 0,
		})
	end
	return result
end

local function applyEquipped(player: Player)
	local profile = profiles[player.UserId]
	local character = player.Character
	if not profile or not hasCurrentProfile(player) or not character then return end
	local definition = profile.Equipped and AuraConfig.Get(profile.Equipped)
	if not definition or not hasAccess(player, definition) then
		AuraEffects.Clear(character)
		return
	end
	AuraEffects.Apply(character, definition, "Idle")
	AuraEffects.SetEnvironment(character, player:GetAttribute("CurrentMountainZone"), definition)
end

local function refreshFreeUnlocks(player: Player)
	local profile = profiles[player.UserId]
	if not profile or not hasCurrentProfile(player) then return end
	local summits = math.max(0, math.floor(player:GetAttribute("Summits") or 0))
	local changedProfile = false
	for _, definition in AuraConfig.Auras do
		if definition.Tier == "Free" and summits >= (definition.SummitsRequired or 0) and not profile.Owned[definition.Id] then
			profile.Owned[definition.Id] = true
			changedProfile = true
		end
	end
	if changedProfile then save(player) end
end

local function loadPlayer(player: Player)
	if not Session.WaitForReady(player) then
		player:SetAttribute("AuraDataUnavailable", true)
		return
	end
	local generation = Session.GetGeneration(player)
	if not generation then return end
	local ok, raw
	local lastError
	-- Retry transient DataStore failures. Never mark a failed load as an empty profile:
	-- doing so could overwrite existing ownership if the player later triggers a save.
	for attempt = 1, 3 do
		ok, raw = pcall(function()
			return store:GetAsync(tostring(player.UserId))
		end)
		if ok then break end
		lastError = raw
		warn("MYTHIC SUMMIT: Aura profile load attempt failed", player.UserId, attempt, raw)
		if attempt < 3 then task.wait(2 ^ attempt) end
	end
	if not ok then
		player:SetAttribute("AuraDataUnavailable", true)
		warn("MYTHIC SUMMIT: Aura profile unavailable after retries", player.UserId, lastError)
		return
	end
	if player.Parent ~= Players then return end
	if not Session.IsReady(player) or Session.GetGeneration(player) ~= generation then
		player:SetAttribute("AuraDataUnavailable", true)
		return
	end
	if typeof(raw) ~= "table" or raw.SessionGeneration ~= generation then
		player:SetAttribute("AuraDataUnavailable", true)
		warn("MYTHIC SUMMIT: Aura session generation mismatch after fenced load", player.UserId)
		return
	end
	player:SetAttribute("AuraDataUnavailable", false)
	profiles[player.UserId] = sanitize(raw)
	profileGenerations[player.UserId] = generation
	loaded[player.UserId] = true
	AuraPurchaseService.Refresh(player)
	-- Marketplace ownership checks yield; do not continue publishing Aura state
	-- if the profile lease changed while those checks were in flight.
	if player.Parent ~= Players or not Session.IsReady(player) or Session.GetGeneration(player) ~= generation then
		player:SetAttribute("AuraDataUnavailable", true)
		return
	end
	refreshFreeUnlocks(player)
	player.CharacterAdded:Connect(function()
		task.wait(0.5)
		applyEquipped(player)
	end)
	if player.Character then task.defer(applyEquipped, player) end
end

local function invoke(player: Player, action: string, value: any?)
	if not hasCurrentProfile(player) or not Session.IsReady(player) then return {ok = false, message = "Aura data belum siap atau sesi tidak tersedia."} end
	local now = os.clock()
	if now - (lastRequest[player.UserId] or 0) < REQUEST_COOLDOWN then
		return {ok = false, message = "Tunggu sebentar sebelum mencoba lagi."}
	end
	lastRequest[player.UserId] = now

	local profile = profiles[player.UserId]
	if action == "GetState" then
		refreshFreeUnlocks(player)
		return {ok = true, catalog = catalogFor(player), equipped = profile.Equipped}
	elseif action == "Equip" then
		if typeof(value) ~= "string" then return {ok = false, message = "Aura tidak valid."} end
		local definition = AuraConfig.Get(value)
		if not definition or not hasAccess(player, definition) then
			return {ok = false, message = "Aura belum dimiliki atau belum terbuka."}
		end
		local previousEquipped = profile.Equipped
		profile.Equipped = value
		if not save(player.UserId) then
			profile.Equipped = previousEquipped
			return {ok = false, message = "Aura gagal disimpan. Coba lagi."}
		end
		applyEquipped(player)
		changed:FireClient(player, "Updated")
		return {ok = true, equipped = value}
	elseif action == "Unequip" then
		local previousEquipped = profile.Equipped
		profile.Equipped = nil
		if not save(player.UserId) then
			profile.Equipped = previousEquipped
			return {ok = false, message = "Perubahan gagal disimpan. Coba lagi."}
		end
		if player.Character then AuraEffects.Clear(player.Character) end
		changed:FireClient(player, "Updated")
		return {ok = true, equipped = nil}
	elseif action == "RefreshEntitlements" then
		local refreshNow = os.clock()
		if refreshNow - (lastEntitlementRefresh[player.UserId] or 0) < ENTITLEMENT_REFRESH_COOLDOWN then
			return {ok = true, catalog = catalogFor(player), equipped = profile.Equipped, refreshThrottled = true}
		end
		lastEntitlementRefresh[player.UserId] = refreshNow
		AuraPurchaseService.Refresh(player)
		if not Session.IsReady(player) then return {ok = false, message = "Sesi profil berubah. Coba lagi."} end
		return {ok = true, catalog = catalogFor(player), equipped = profile.Equipped}
	end
	return {ok = false, message = "Permintaan tidak dikenal."}
end

function AuraService.GrantAura(player: Player, auraId: string): boolean
	-- Server-only reward hook. Never expose this function through a client RemoteEvent.
	local definition = AuraConfig.Get(auraId)
	local profile = profiles[player.UserId]
	if not definition or not profile or not hasCurrentProfile(player) or not Session.IsReady(player) then return false end
	local wasOwned = profile.Owned[auraId] == true
	profile.Owned[auraId] = true
	local saved = save(player.UserId)
	if not saved and not wasOwned then profile.Owned[auraId] = nil end
	if saved then changed:FireClient(player, "Updated") end
	return saved
end

function AuraService.Flush(player: Player): boolean
	if not hasCurrentProfile(player) then return true end
	return save(player)
end

function AuraService.Init()
	local folder = ReplicatedStorage:FindFirstChild("AuraRemotes")
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "AuraRemotes"
		folder.Parent = ReplicatedStorage
	end
	remote = Instance.new("RemoteFunction")
	remote.Name = "AuraRequest"
	remote.Parent = folder
	changed = Instance.new("RemoteEvent")
	changed.Name = "AuraChanged"
	changed.Parent = folder
	remote.OnServerInvoke = invoke

	AuraPurchaseService.Init()
	local function bindPlayer(player: Player)
		-- Immediately clear replicated cosmetic effects when the coordinator
		-- marks this Player instance unavailable or its lease is lost.
		local previousConnections = playerAttributeConnections[player.UserId]
		if previousConnections then
			for _, connection in previousConnections do connection:Disconnect() end
		end
		playerAttributeConnections[player.UserId] = {
			player:GetAttributeChangedSignal("Summits"):Connect(function()
				if loaded[player.UserId] then refreshFreeUnlocks(player) end
			end),
			player:GetAttributeChangedSignal("ProfileSessionReady"):Connect(function()
				if not Session.IsReady(player) and player.Character then
					AuraEffects.Clear(player.Character)
				end
			end),
			player:GetAttributeChangedSignal("ProfileSessionUnavailable"):Connect(function()
				if player:GetAttribute("ProfileSessionUnavailable") == true and player.Character then
					AuraEffects.Clear(player.Character)
				end
			end),
		}
		attributeConnectionOwners[player.UserId] = player
		task.spawn(loadPlayer, player)
	end
	Players.PlayerAdded:Connect(bindPlayer)
	for _, player in Players:GetPlayers() do bindPlayer(player) end
	Players.PlayerRemoving:Connect(function(player)
		local userId = player.UserId
		if player.Character then AuraEffects.Clear(player.Character) end
		local removingGeneration = profileGenerations[userId] or Session.GetGeneration(player)
		if characterConnectionOwners[userId] == player then
			local characterConnection = characterAddedConnections[userId]
			if characterConnection then characterConnection:Disconnect() end
			characterAddedConnections[userId] = nil
			characterConnectionOwners[userId] = nil
		end
		if attributeConnectionOwners[userId] == player then
			local attributeConnections = playerAttributeConnections[userId]
			if attributeConnections then
				for _, connection in attributeConnections do connection:Disconnect() end
			end
			playerAttributeConnections[userId] = nil
			attributeConnectionOwners[userId] = nil
		end
		-- Keep the cached profile available to the coordinator's flush barrier.
		task.spawn(function()
			while Session.IsReady(player) do task.wait(0.05) end
			-- A delayed cleanup from an old Player must not erase a rapid rejoin.
			if not removingGeneration or profileGenerations[userId] ~= removingGeneration then return end
			profiles[userId] = nil
			loaded[userId] = nil
			profileGenerations[userId] = nil
			lastRequest[userId] = nil
			lastEntitlementRefresh[userId] = nil
			local zoneConnection = zoneConnections[userId]
			if zoneConnection then zoneConnection:Disconnect() end
			zoneConnections[userId] = nil
		end)
	end)

	task.spawn(function()
		while true do
			task.wait(Config.AutosaveIntervalSeconds)
			for _, player in Players:GetPlayers() do
				if profiles[player.UserId] then task.spawn(save, player) end
			end
		end
	end)
	-- ProfileSessionCoordinator is the sole shutdown owner. AuraService.Flush
	-- participates in its per-player barrier before the session lease is released.

	-- Adaptive state is observed on the server so effects replicate to every client.
	local function bindCharacter(player: Player, character: Model)
		if boundCharacters[character] then return end
		local humanoid = character:WaitForChild("Humanoid", 10)
		if not humanoid or not humanoid:IsA("Humanoid") or player.Character ~= character or not Session.IsReady(player) then return end
		boundCharacters[character] = true
		local lastState = ""
		local function updateEnvironment()
			local profile = profiles[player.UserId]
			local definition = profile and profile.Equipped and AuraConfig.Get(profile.Equipped)
			if definition and hasAccess(player, definition) then
				AuraEffects.SetEnvironment(character, player:GetAttribute("CurrentMountainZone"), definition)
			end
		end
		local previousZoneConnection = zoneConnections[player.UserId]
		if previousZoneConnection then previousZoneConnection:Disconnect() end
		zoneConnections[player.UserId] = player:GetAttributeChangedSignal("CurrentMountainZone"):Connect(updateEnvironment)
		updateEnvironment()
		local function update(state: string)
			local profile = profiles[player.UserId]
			local definition = profile and profile.Equipped and AuraConfig.Get(profile.Equipped)
			if definition and hasAccess(player, definition) and state ~= lastState then
				lastState = state
				AuraEffects.SetAdaptiveState(character, state, definition)
			end
		end
		humanoid.Running:Connect(function(speed)
			if humanoid:GetState() == Enum.HumanoidStateType.Jumping or humanoid:GetState() == Enum.HumanoidStateType.Freefall then return end
			update(if speed > 1 then "Movement" else "Idle")
		end)
		humanoid.StateChanged:Connect(function(_, newState)
			if newState == Enum.HumanoidStateType.Jumping or newState == Enum.HumanoidStateType.Freefall then
				update("Jump")
			elseif newState == Enum.HumanoidStateType.Landed then
				update("Landing")
				task.delay(0.35, function()
					if humanoid.Parent then update(if humanoid.MoveDirection.Magnitude > 0.1 then "Movement" else "Idle") end
				end)
			end
		end)
	end

	local function bindCharacterAdded(player: Player)
		local previous = characterAddedConnections[player.UserId]
		if previous then previous:Disconnect() end
		characterAddedConnections[player.UserId] = player.CharacterAdded:Connect(function(character)
			bindCharacter(player, character)
		end)
		characterConnectionOwners[player.UserId] = player
		if player.Character then task.defer(bindCharacter, player, player.Character) end
	end
	Players.PlayerAdded:Connect(bindCharacterAdded)
	for _, player in Players:GetPlayers() do bindCharacterAdded(player) end
end

return AuraService
