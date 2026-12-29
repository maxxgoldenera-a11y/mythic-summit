--!strict
-- Persistent player profile service.
-- Profile mutations are fenced by the shared cross-server session coordinator.
-- Summit awards use an idempotent receipt keyed to the active expedition.

local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")

local Config = require(script.Parent.Config)
local Session = require(script.Parent.ProfileSessionCoordinator)
local profileStore = DataStoreService:GetDataStore(Config.DataStores.PlayerProfiles)
local LeaderboardService = require(script.Parent.LeaderboardService)

local PlayerDataService = {}

export type AudioSettings = {
	BackgroundMusic: number,
	AmbientSound: number,
	SoundEffects: number,
	CharacterVoice: number,
	Quality: string,
}

export type Profile = {
	Summits: number,
	BestTimeMs: number,
	CreatedAt: number,
	UpdatedAt: number,
	LastAwardedExpeditionId: string?,
	SessionGeneration: number,
	AudioSettings: AudioSettings,
	MysteryDiscoveries: {[string]: boolean},
	AchievementProgress: {[string]: number},
	Achievements: {[string]: boolean},
	UnlockedTitles: {[string]: boolean},
	EquippedTitle: string?,
	TitlesHidden: boolean,
	SelectedAchievements: {string},
	StoryArchive: {[string]: boolean},
}

local function defaultAudioSettings(): AudioSettings
	return {BackgroundMusic=1, AmbientSound=1, SoundEffects=1, CharacterVoice=1, Quality="High"}
end

local profiles: {[number]: Profile} = {}
local loaded: {[number]: boolean} = {}
local saving: {[number]: boolean} = {}
local MAX_BEST_TIME_MS = 24 * 60 * 60 * 1000

local function isFiniteNumber(value: any): boolean
	return typeof(value) == "number" and value == value and value > -math.huge and value < math.huge
end

local function newProfile(): Profile
	local now = os.time()
	return {
		Summits = 0,
		BestTimeMs = 0,
		CreatedAt = now,
		UpdatedAt = now,
		LastAwardedExpeditionId = nil,
		SessionGeneration = 0,
		AudioSettings = defaultAudioSettings(),
}
end

local function sanitize(raw: any): Profile
	local profile = newProfile()
	if typeof(raw) ~= "table" then return profile end

	if isFiniteNumber(raw.Summits) then
		profile.Summits = math.max(0, math.floor(raw.Summits))
	end
	if isFiniteNumber(raw.BestTimeMs) then
		profile.BestTimeMs = math.clamp(math.floor(raw.BestTimeMs), 0, MAX_BEST_TIME_MS)
	end
	if isFiniteNumber(raw.CreatedAt) then
		profile.CreatedAt = math.max(0, math.floor(raw.CreatedAt))
	end
	if isFiniteNumber(raw.UpdatedAt) then
		profile.UpdatedAt = math.max(0, math.floor(raw.UpdatedAt))
	end
	if typeof(raw.LastAwardedExpeditionId) == "string" then profile.LastAwardedExpeditionId = raw.LastAwardedExpeditionId end
	if isFiniteNumber(raw.SessionGeneration) then profile.SessionGeneration = raw.SessionGeneration end
	if typeof(raw.AudioSettings) == "table" then
		for _, key in {"BackgroundMusic", "AmbientSound", "SoundEffects", "CharacterVoice"} do
			if isFiniteNumber(raw.AudioSettings[key]) then
				profile.AudioSettings[key] = math.clamp(raw.AudioSettings[key], 0, 1)
			end
		end
		if raw.AudioSettings.Quality == "Low" or raw.AudioSettings.Quality == "Medium" or raw.AudioSettings.Quality == "High" then
			profile.AudioSettings.Quality = raw.AudioSettings.Quality
		end
	end
	local function copyBooleanMap(source: any): {[string]: boolean}
		local result = {}
		if typeof(source) == "table" then
			for key, value in source do
				if typeof(key) == "string" and #key > 0 and #key <= 80 and value == true then result[key] = true end
			end
		end
		return result
	end
	local function copyNumberMap(source: any): {[string]: number}
		local result = {}
		if typeof(source) == "table" then
			for key, value in source do
				if typeof(key) == "string" and #key > 0 and #key <= 80 and isFiniteNumber(value) then
					result[key] = math.clamp(value, 0, 1000000)
				end
			end
		end
		return result
	end
	profile.MysteryDiscoveries = copyBooleanMap(raw.MysteryDiscoveries)
	profile.Achievements = copyBooleanMap(raw.Achievements)
	profile.UnlockedTitles = copyBooleanMap(raw.UnlockedTitles)
	profile.StoryArchive = copyBooleanMap(raw.StoryArchive)
	profile.AchievementProgress = copyNumberMap(raw.AchievementProgress)
	if typeof(raw.EquippedTitle) == "string" and #raw.EquippedTitle <= 80 and profile.UnlockedTitles[raw.EquippedTitle] then profile.EquippedTitle = raw.EquippedTitle end
	profile.TitlesHidden = raw.TitlesHidden == true
	if typeof(raw.SelectedAchievements) == "table" then
		local seen = {}
		for _, id in raw.SelectedAchievements do
			if typeof(id) == "string" and #id > 0 and #id <= 80 and not profile.Achievements[id] and not seen[id] and #profile.SelectedAchievements < 3 then
				seen[id] = true
				table.insert(profile.SelectedAchievements, id)
			end
		end
	end
	return profile
end

function PlayerDataService.IsLoaded(player: Player): boolean
	if loaded[player.UserId] ~= true or not Session.IsReady(player) then return false end
	local generation = Session.GetGeneration(player)
	local profile = profiles[player.UserId]
	return generation ~= nil and profile ~= nil and profile.SessionGeneration == generation
end

function PlayerDataService.GetProfile(player: Player): Profile?
	if not PlayerDataService.IsLoaded(player) then return nil end
	return profiles[player.UserId]
end

function PlayerDataService.GetBestTimeMs(player: Player): number?
	if not PlayerDataService.IsLoaded(player) then return nil end
	local profile = profiles[player.UserId]
	return profile and profile.BestTimeMs or nil
end

function PlayerDataService.LoadPlayer(player: Player): boolean
	if not Session.WaitForReady(player) then
		player:SetAttribute("ProfileDataUnavailable", true)
		return false
	end
	local generation = Session.GetGeneration(player)
	if not generation then return false end
	local key = tostring(player.UserId)
	local success, result
	local lastError
	for attempt = 1, 3 do
		success, result = pcall(function()
			return profileStore:GetAsync(key)
		end)
		if success then break end
		lastError = result
		warn("MYTHIC SUMMIT: profile load attempt failed", player.UserId, attempt, result)
		if attempt < 3 then task.wait(2 ^ attempt) end
	end

	if not success then
		player:SetAttribute("ProfileDataUnavailable", true)
		warn("MYTHIC SUMMIT: profile unavailable after retries", player.UserId, lastError)
		return false
	end

	if player.Parent ~= Players then return false end
	if not Session.IsReady(player) or Session.GetGeneration(player) ~= generation then
		player:SetAttribute("ProfileDataUnavailable", true)
		return false
	end
	if typeof(result) ~= "table" or result.SessionGeneration ~= generation then
		player:SetAttribute("ProfileDataUnavailable", true)
		warn("MYTHIC SUMMIT: profile generation mismatch after fenced load", player.UserId)
		return false
	end
	profiles[player.UserId] = sanitize(result)
	loaded[player.UserId] = true
	player:SetAttribute("ProfileDataUnavailable", false)
	player:SetAttribute("Summits", profiles[player.UserId].Summits)
	player:SetAttribute("BestTimeMs", profiles[player.UserId].BestTimeMs)
	player:SetAttribute("BestTimeNotice", nil)
	-- Reconcile the derived global ranking from the durable profile on every join.
	-- This repairs a leaderboard projection missed during a previous server outage.
	LeaderboardService.SetSummits(player.UserId, profiles[player.UserId].Summits)
	return true
end

function PlayerDataService.AddSummit(player: Player): (boolean, number?)
	if not PlayerDataService.IsLoaded(player) or not Session.IsReady(player) then
		return false, nil
	end

	local key = tostring(player.UserId)
	local generation = Session.GetGeneration(player)
	if not generation then return false, nil end
	local success, result = pcall(function()
		return profileStore:UpdateAsync(key, function(raw)
			if not Session.IsReady(player) or Session.GetGeneration(player) ~= generation then return nil end
			if typeof(raw) ~= "table" or raw.SessionGeneration ~= generation then return nil end
			local data = sanitize(raw)
			data.Summits += 1
			data.SessionGeneration = generation
			data.UpdatedAt = os.time()
			return data
		end)
	end)

	if not success or typeof(result) ~= "table" or result.SessionGeneration ~= generation then
		warn("MYTHIC SUMMIT: summit save failed for", player.UserId, result)
		return false, nil
	end

	local profile = sanitize(result)
	profiles[player.UserId] = profile
	player:SetAttribute("Summits", profile.Summits)
	return true, profile.Summits
end

function PlayerDataService.AwardSummitForExpedition(player: Player, expeditionId: string, runTimeMs: number?): (boolean, number?, boolean, boolean)
	if not PlayerDataService.IsLoaded(player) or not Session.IsReady(player) or expeditionId == "" then return false, nil, false, false end
	local generation = Session.GetGeneration(player)
	if not generation then return false, nil, false, false end
	local acceptedRunTime: number? = nil
	if typeof(runTimeMs) == "number" and runTimeMs == runTimeMs
		and runTimeMs > -math.huge and runTimeMs < math.huge and runTimeMs >= 30000
		and runTimeMs <= MAX_BEST_TIME_MS and runTimeMs % 1 == 0 then
		acceptedRunTime = math.floor(runTimeMs)
	end
	local previousBest = profiles[player.UserId] and profiles[player.UserId].BestTimeMs or 0
	local awardedNow = false
	local ok, result = pcall(function()
		return profileStore:UpdateAsync(tostring(player.UserId), function(raw)
			if not Session.IsReady(player) or Session.GetGeneration(player) ~= generation then return nil end
			if typeof(raw) ~= "table" or raw.SessionGeneration ~= generation then return nil end
			local data = sanitize(raw)
			awardedNow = false
			if data.LastAwardedExpeditionId ~= expeditionId then
				data.Summits += 1
				data.LastAwardedExpeditionId = expeditionId
				awardedNow = true
			end
			-- The expedition receipt and personal-best update share one atomic write.
			-- A retry after a lost response cannot award another Summit or regress the PB.
			if acceptedRunTime and (data.BestTimeMs == 0 or acceptedRunTime < data.BestTimeMs) then
				data.BestTimeMs = acceptedRunTime
			end
			data.SessionGeneration = generation
			data.UpdatedAt = os.time()
			return data
		end)
	end)
	if not ok or typeof(result) ~= "table" or result.SessionGeneration ~= generation then
		warn("MYTHIC SUMMIT: expedition summit receipt failed", player.UserId, expeditionId, result)
		return false, nil, false, false
	end
	if not Session.IsReady(player) or Session.GetGeneration(player) ~= generation then
		-- The expedition receipt may already be durable. A later valid session
		-- can retry the checkpoint reset without receiving another Summit.
		return false, nil, false, false
	end
	local profile = sanitize(result)
	local newBest = profile.BestTimeMs > 0 and (previousBest == 0 or profile.BestTimeMs < previousBest)
	profiles[player.UserId] = profile
	player:SetAttribute("Summits", profile.Summits)
	player:SetAttribute("BestTimeMs", profile.BestTimeMs)
	return true, profile.Summits, awardedNow, newBest
end

function PlayerDataService.SavePlayer(player: Player): boolean
	local userId = player.UserId
	-- Wait for an in-flight autosave instead of silently skipping the leave/shutdown save.
	while saving[userId] do task.wait(0.05) end
	local profile = profiles[userId]
	if not profile then return true end
	if not Session.IsReady(player) then return false end
	local generation = Session.GetGeneration(player)
	if not generation then return false end
	-- A cache from a prior generation is not this Player's snapshot. The current
	-- LoadPlayer task will replace it; never write it under the new generation.
	if profile.SessionGeneration ~= generation then return true end

	saving[userId] = true
	local key = tostring(userId)
	local snapshot = sanitize(profile)
	local success, result = pcall(function()
		return profileStore:UpdateAsync(key, function(raw)
			if not Session.IsReady(player) or Session.GetGeneration(player) ~= generation then return nil end
			if typeof(raw) ~= "table" or raw.SessionGeneration ~= generation then return nil end
			local stored = sanitize(raw)
			-- Do not overwrite an increment that may have happened in another server.
			stored.Summits = math.max(stored.Summits, snapshot.Summits)
			-- BestTimeMs is a duration, so a smaller positive value is better.
			-- Zero means "no recorded run" and must never erase a valid time.
			if snapshot.BestTimeMs > 0 then
				stored.BestTimeMs = if stored.BestTimeMs > 0
					then math.min(stored.BestTimeMs, snapshot.BestTimeMs)
					else snapshot.BestTimeMs
			end
			-- Never regress the durable expedition receipt from a newer UpdateAsync award.
			if not stored.LastAwardedExpeditionId and snapshot.LastAwardedExpeditionId then
				stored.LastAwardedExpeditionId = snapshot.LastAwardedExpeditionId
			end
			stored.AudioSettings = table.clone(snapshot.AudioSettings)
			stored.MysteryDiscoveries = table.clone(snapshot.MysteryDiscoveries)
			stored.AchievementProgress = table.clone(snapshot.AchievementProgress)
			stored.Achievements = table.clone(snapshot.Achievements)
			stored.UnlockedTitles = table.clone(snapshot.UnlockedTitles)
			stored.EquippedTitle = snapshot.EquippedTitle
			stored.TitlesHidden = snapshot.TitlesHidden
			stored.SelectedAchievements = table.clone(snapshot.SelectedAchievements)
			stored.StoryArchive = table.clone(snapshot.StoryArchive)
			stored.SessionGeneration = generation
			stored.UpdatedAt = os.time()
			return stored
		end)
	end)
	local saved = success and typeof(result) == "table" and result.SessionGeneration == generation
	if not saved then warn("MYTHIC SUMMIT: profile save failed or session fence rejected write for", userId, result) end
	saving[userId] = nil
	return saved
end



function PlayerDataService.GetAudioSettings(player: Player): AudioSettings?
	if not PlayerDataService.IsLoaded(player) then return nil end
	return table.clone(profiles[player.UserId].AudioSettings)
end

function PlayerDataService.SetAudioSettings(player: Player, raw: any): boolean
	if typeof(raw) ~= "table" or not PlayerDataService.IsLoaded(player) then return false end
	local profile = profiles[player.UserId]
	local generation = Session.GetGeneration(player)
	if not generation or profile.SessionGeneration ~= generation then return false end
	local nextSettings = table.clone(profile.AudioSettings)
	for _, key in {"BackgroundMusic", "AmbientSound", "SoundEffects", "CharacterVoice"} do
		local value = raw[key]
		if typeof(value) ~= "number" or value ~= value or value == math.huge or value == -math.huge then return false end
		nextSettings[key] = math.clamp(value, 0, 1)
	end
	if raw.Quality ~= "Low" and raw.Quality ~= "Medium" and raw.Quality ~= "High" then return false end
	nextSettings.Quality = raw.Quality
	local previous = profile.AudioSettings
	profile.AudioSettings = nextSettings
	if not PlayerDataService.SavePlayer(player) then
		if PlayerDataService.IsLoaded(player) then profile.AudioSettings = previous end
		return false
	end
	return PlayerDataService.IsLoaded(player)
end



local function saveProgressionMutation(player: Player, mutation: () -> ()): boolean
	if not PlayerDataService.IsLoaded(player) then return false end
	local profile = profiles[player.UserId]
	local generation = Session.GetGeneration(player)
	if not generation or profile.SessionGeneration ~= generation then return false end
	local previous = {
		MysteryDiscoveries=table.clone(profile.MysteryDiscoveries),
		AchievementProgress=table.clone(profile.AchievementProgress),
		Achievements=table.clone(profile.Achievements),
		UnlockedTitles=table.clone(profile.UnlockedTitles),
		EquippedTitle=profile.EquippedTitle,
		TitlesHidden=profile.TitlesHidden,
		SelectedAchievements=table.clone(profile.SelectedAchievements),
		StoryArchive=table.clone(profile.StoryArchive),
	}
	mutation()
	if PlayerDataService.SavePlayer(player) then return true end
	if PlayerDataService.IsLoaded(player) and Session.GetGeneration(player) == generation then
		profile.MysteryDiscoveries = previous.MysteryDiscoveries
		profile.AchievementProgress = previous.AchievementProgress
		profile.Achievements = previous.Achievements
		profile.UnlockedTitles = previous.UnlockedTitles
		profile.EquippedTitle = previous.EquippedTitle
		profile.TitlesHidden = previous.TitlesHidden
		profile.SelectedAchievements = previous.SelectedAchievements
		profile.StoryArchive = previous.StoryArchive
	end
	return false
end

function PlayerDataService.GetProgression(player: Player)
	if not PlayerDataService.IsLoaded(player) then return nil end
	local profile = profiles[player.UserId]
	return {
		MysteryDiscoveries=table.clone(profile.MysteryDiscoveries),
		AchievementProgress=table.clone(profile.AchievementProgress),
		Achievements=table.clone(profile.Achievements),
		UnlockedTitles=table.clone(profile.UnlockedTitles),
		EquippedTitle=profile.EquippedTitle,
		TitlesHidden=profile.TitlesHidden,
		SelectedAchievements=table.clone(profile.SelectedAchievements),
		StoryArchive=table.clone(profile.StoryArchive),
	}
end

function PlayerDataService.SetMysteryDiscovered(player: Player, mysteryId: string): (boolean, boolean)
	if typeof(mysteryId) ~= "string" or #mysteryId == 0 or #mysteryId > 80 or not PlayerDataService.IsLoaded(player) then return false, false end
	local profile = profiles[player.UserId]
	if profile.MysteryDiscoveries[mysteryId] then return true, false end
	local saved = saveProgressionMutation(player, function() profile.MysteryDiscoveries[mysteryId] = true end)
	return saved, saved
end

function PlayerDataService.UpdateAchievementProgressBatch(player: Player, updates: {any}): (boolean, {[string]: any})
	if typeof(updates) ~= "table" or #updates > 18 or not PlayerDataService.IsLoaded(player) then return false, {} end
	local profile = profiles[player.UserId]
	local results: {[string]: any} = {}
	local seen = {}
	local changed = false
	for _, update in updates do
		if typeof(update) ~= "table" or typeof(update.Id) ~= "string" or #update.Id == 0 or #update.Id > 80
			or typeof(update.TitleId) ~= "string" or #update.TitleId == 0 or #update.TitleId > 80
			or not isFiniteNumber(update.Progress) or not isFiniteNumber(update.Target) or update.Target <= 0
			or seen[update.Id] then return false, {} end
		seen[update.Id] = true
		local current = profile.AchievementProgress[update.Id] or 0
		local nextProgress = math.max(current, math.clamp(update.Progress, 0, update.Target))
		local wasCompleted = profile.Achievements[update.Id] == true
		local completed = wasCompleted or nextProgress >= update.Target
		local newlyCompleted = not wasCompleted and completed
		if nextProgress ~= current or newlyCompleted then changed = true end
		results[update.Id] = {
			Progress=nextProgress,
			Completed=completed,
			NewlyCompleted=newlyCompleted,
			Target=update.Target,
			TitleId=update.TitleId,
		}
	end
	if not changed then return true, results end
	local saved = saveProgressionMutation(player, function()
		local completedIds = {}
		for id, result in results do
			profile.AchievementProgress[id] = result.Progress
			if result.Completed then
				profile.Achievements[id] = true
				profile.UnlockedTitles[result.TitleId] = true
				completedIds[id] = true
			end
		end
		if next(completedIds) then
			local selected = {}
			for _, id in profile.SelectedAchievements do
				if not completedIds[id] then table.insert(selected, id) end
			end
			profile.SelectedAchievements = selected
		end
	end)
	return saved, if saved then results else {}
end

function PlayerDataService.UpdateAchievementProgress(player: Player, achievementId: string, progress: number, target: number, titleId: string): (boolean, number, boolean)
	local saved, results = PlayerDataService.UpdateAchievementProgressBatch(player, {
		{Id=achievementId, Progress=progress, Target=target, TitleId=titleId},
	})
	local result = results[achievementId]
	return saved, if result then result.Progress else 0, saved and result ~= nil and result.Completed == true
end

function PlayerDataService.UnlockTitle(player: Player, titleId: string): boolean
	if typeof(titleId) ~= "string" or #titleId == 0 or #titleId > 80 or not PlayerDataService.IsLoaded(player) then return false end
	local profile = profiles[player.UserId]
	if profile.UnlockedTitles[titleId] then return true end
	return saveProgressionMutation(player, function() profile.UnlockedTitles[titleId] = true end)
end

function PlayerDataService.SetEquippedTitle(player: Player, titleId: string?): boolean
	if not PlayerDataService.IsLoaded(player) then return false end
	local profile = profiles[player.UserId]
	if titleId ~= nil and (typeof(titleId) ~= "string" or #titleId > 80 or not profile.UnlockedTitles[titleId]) then return false end
	return saveProgressionMutation(player, function() profile.EquippedTitle = titleId end)
end

function PlayerDataService.SetTitlesHidden(player: Player, hidden: boolean): boolean
	if typeof(hidden) ~= "boolean" or not PlayerDataService.IsLoaded(player) then return false end
	local profile = profiles[player.UserId]
	return saveProgressionMutation(player, function() profile.TitlesHidden = hidden end)
end

function PlayerDataService.SetSelectedAchievements(player: Player, ids: {string}): boolean
	if typeof(ids) ~= "table" or not PlayerDataService.IsLoaded(player) then return false end
	local profile = profiles[player.UserId]
	local nextIds = {}
	local seen = {}
	for _, id in ids do
		if typeof(id) ~= "string" or #id == 0 or #id > 80 then return false end
		if not profile.Achievements[id] and not seen[id] and #nextIds < 3 then
			seen[id] = true
			table.insert(nextIds, id)
		end
	end
	return saveProgressionMutation(player, function() profile.SelectedAchievements = nextIds end)
end

function PlayerDataService.AddStoryArchive(player: Player, storyId: string): boolean
	if typeof(storyId) ~= "string" or #storyId == 0 or #storyId > 80 or not PlayerDataService.IsLoaded(player) then return false end
	local profile = profiles[player.UserId]
	if profile.StoryArchive[storyId] then return true end
	return saveProgressionMutation(player, function() profile.StoryArchive[storyId] = true end)
end

function PlayerDataService.Flush(player: Player): boolean
	return PlayerDataService.SavePlayer(player)
end

function PlayerDataService.Init()
	Players.PlayerAdded:Connect(function(player)
		PlayerDataService.LoadPlayer(player)
	end)

	for _, player in Players:GetPlayers() do
		task.spawn(PlayerDataService.LoadPlayer, player)
	end

	Players.PlayerRemoving:Connect(function(player)
		-- ProfileSessionCoordinator owns the authoritative leave flush. Keep the
		-- in-memory snapshot until release, then clear only the generation that
		-- belonged to this Player instance. A rapid same-server rejoin may already
		-- have loaded a newer generation by the time this cleanup task resumes.
		local userId = player.UserId
		local removingGeneration = Session.GetGeneration(player) or (profiles[userId] and profiles[userId].SessionGeneration)
		task.spawn(function()
			while Session.IsReady(player) do task.wait(0.05) end
			local current = profiles[userId]
			if removingGeneration and current and current.SessionGeneration == removingGeneration then
				profiles[userId] = nil
				loaded[userId] = nil
			end
		end)
	end)

	task.spawn(function()
		while true do
			task.wait(Config.AutosaveIntervalSeconds)
			for _, player in Players:GetPlayers() do
				task.spawn(PlayerDataService.SavePlayer, player)
			end
		end
	end)

	-- ProfileSessionCoordinator is the sole shutdown owner. It invokes this
	-- service through the registered Flush barrier before releasing each lease.
end

return PlayerDataService
