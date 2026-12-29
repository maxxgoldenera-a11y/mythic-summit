--!strict
-- Server-authoritative 18-achievement and player-title progression.
-- Badge IDs are configured in Config.Badges; zero means the Roblox badge asset
-- has not been created/configured yet.

local BadgeService = game:GetService("BadgeService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(script.Parent.Config)
local PlayerDataService = require(script.Parent.PlayerDataService)

local Service = {}
local actionTimes: {[number]: number} = {}
local badgeAttempts: {[Player]: {[string]: boolean}} = setmetatable({}, {__mode="k"})

local ACHIEVEMENTS = {
	{Id="explore_whispering_forest", Name="Whispering Wanderer", Description="Discover the quiet paths of the Whispering Forest.", Requirement="Visit Whispering Forest", Category="Exploration", TitleId="WhisperingWanderer", Icon="🌲", Target=1, Zone="Whispering Forest"},
	{Id="explore_azure_falls", Name="Azure Explorer", Description="Explore the waterfalls and streams of Azure Falls.", Requirement="Visit Azure Falls", Category="Exploration", TitleId="AzureExplorer", Icon="💧", Target=1, Zone="Azure Falls"},
	{Id="explore_forgotten_ridge", Name="Ridge Seeker", Description="Reach the Forgotten Ridge.", Requirement="Visit Forgotten Ridge", Category="Exploration", TitleId="RidgeSeeker", Icon="🪨", Target=1, Zone="Forgotten Ridge"},
	{Id="explore_frozen_reverie", Name="Frozen Voyager", Description="Explore Frozen Reverie.", Requirement="Visit Frozen Reverie", Category="Exploration", TitleId="FrozenVoyager", Icon="❄️", Target=1, Zone="Frozen Reverie"},
	{Id="explore_heavens_edge", Name="Skybound", Description="Reach Heaven's Edge.", Requirement="Visit Heaven's Edge", Category="Exploration", TitleId="Skybound", Icon="☁️", Target=1, Zone="Heaven's Edge"},
	{Id="explore_celestial_summit", Name="Celestial Explorer", Description="Discover the Celestial Summit.", Requirement="Visit Celestial Summit", Category="Exploration", TitleId="CelestialExplorer", Icon="✨", Target=1, Zone="Celestial Summit"},

	{Id="climb_checkpoint_03", Name="First Ascent", Description="Make steady progress up the mountain.", Requirement="Reach checkpoint 3", Category="Climbing Progress", TitleId="FirstAscent", Icon="🥾", Target=3, Checkpoint=3},
	{Id="climb_checkpoint_06", Name="Steady Climber", Description="Keep moving higher.", Requirement="Reach checkpoint 6", Category="Climbing Progress", TitleId="SteadyClimber", Icon="⛰️", Target=6, Checkpoint=6},
	{Id="climb_checkpoint_09", Name="Halfway There", Description="Reach the middle of the climb.", Requirement="Reach checkpoint 9", Category="Climbing Progress", TitleId="HalfwayThere", Icon="🧭", Target=9, Checkpoint=9},
	{Id="climb_checkpoint_12", Name="High Altitude", Description="Continue toward the upper mountain.", Requirement="Reach checkpoint 12", Category="Climbing Progress", TitleId="HighAltitude", Icon="🏔️", Target=12, Checkpoint=12},
	{Id="climb_checkpoint_15", Name="Above the Clouds", Description="Climb beyond the clouds.", Requirement="Reach checkpoint 15", Category="Climbing Progress", TitleId="AboveTheClouds", Icon="🌤️", Target=15, Checkpoint=15},
	{Id="climb_checkpoint_18", Name="Final Approach", Description="Reach the final checkpoint.", Requirement="Reach checkpoint 18", Category="Climbing Progress", TitleId="FinalApproach", Icon="🚩", Target=18, Checkpoint=18},

	{Id="lore_first_encounter", Name="A Quiet Presence", Description="Meet the Lonely Soul.", Requirement="Discover a Lonely Soul encounter", Category="Lonely Soul & Lore", TitleId="QuietPresence", Icon="🌙", Target=1},
	{Id="lore_memory_fragments", Name="Fragments of Memory", Description="Collect the six story Memory Fragments.", Requirement="Collect all 6 Memory Fragments", Category="Lonely Soul & Lore", TitleId="MemoryKeeper", Icon="📜", Target=6},
	{Id="lore_story_complete", Name="Eternal Echo", Description="Complete the summit story.", Requirement="Complete the summit story", Category="Lonely Soul & Lore", TitleId="EternalEcho", Icon="🕯️", Target=1},

	{Id="mystery_first_discovery", Name="Curious Mind", Description="Uncover a secret hidden in the mountain.", Requirement="Discover your first mystery", Category="Mystery Journal", TitleId="CuriousMind", Icon="🔎", Target=1},
	{Id="mystery_all_discovered", Name="Master of Mysteries", Description="Uncover every mystery across all six zones.", Requirement="Discover 100% of all mysteries", Category="Mystery Journal", TitleId="MasterOfMysteries", Icon="📖", Target=1},

	{Id="summit_the_winner", Name="The Winner", Description="Complete the climb and reach the summit.", Requirement="Complete the summit", Category="Summit Completion", TitleId="TheWinner", Icon="🏆", Target=1},
}

local TITLES = {}
for _, achievement in ACHIEVEMENTS do
	table.insert(TITLES, {
		Id=achievement.TitleId, Name=achievement.Name, Icon=achievement.Icon,
		Description="Earned by completing: " .. achievement.Requirement,
		Requirement=achievement.Requirement,
	})
end

local function getBadgeId(achievementId: string): number
	if achievementId == "summit_the_winner" then
		return tonumber(Config.Badges.FirstSummit) or 0
	end
	local configured = Config.Badges.Achievements
	return if typeof(configured) == "table" then tonumber(configured[achievementId]) or 0 else 0
end

local remotes = ReplicatedStorage:FindFirstChild("MythicAchievementRemotes") :: Folder?
if not remotes then
	remotes = Instance.new("Folder")
	remotes.Name = "MythicAchievementRemotes"
	remotes.Parent = ReplicatedStorage
end
local getState = remotes:FindFirstChild("GetState") :: RemoteFunction?
if not getState then
	getState = Instance.new("RemoteFunction")
	getState.Name = "GetState"
	getState.Parent = remotes
end
local setTracked = remotes:FindFirstChild("SetTracked") :: RemoteFunction?
if not setTracked then
	setTracked = Instance.new("RemoteFunction")
	setTracked.Name = "SetTracked"
	setTracked.Parent = remotes
end
local setTitle = remotes:FindFirstChild("SetTitle") :: RemoteFunction?
if not setTitle then
	setTitle = Instance.new("RemoteFunction")
	setTitle.Name = "SetTitle"
	setTitle.Parent = remotes
end
local setTitlesHidden = remotes:FindFirstChild("SetTitlesHidden") :: RemoteFunction?
if not setTitlesHidden then
	setTitlesHidden = Instance.new("RemoteFunction")
	setTitlesHidden.Name = "SetTitlesHidden"
	setTitlesHidden.Parent = remotes
end
local achievementEvent = remotes:FindFirstChild("AchievementEvent") :: RemoteEvent?
if not achievementEvent then
	achievementEvent = Instance.new("RemoteEvent")
	achievementEvent.Name = "AchievementEvent"
	achievementEvent.Parent = remotes
end

local function awardBadge(player: Player, achievementId: string)
	local badgeId = getBadgeId(achievementId)
	if badgeId <= 0 then return end
	local attempts = badgeAttempts[player]
	if not attempts then attempts = {}; badgeAttempts[player] = attempts end
	if attempts[achievementId] then return end
	attempts[achievementId] = true
	task.spawn(function()
		local hasOk, owns = pcall(function() return BadgeService:UserHasBadgeAsync(player.UserId, badgeId) end)
		if not hasOk then attempts[achievementId] = nil; return end
		if owns then return end
		local ok = pcall(function() BadgeService:AwardBadgeAsync(player.UserId, badgeId) end)
		if not ok then attempts[achievementId] = nil end
	end)
end

local function refreshAttributes(player: Player)
	local progression = PlayerDataService.GetProgression(player)
	if not progression then return end
	local completed = 0
	for _, definition in ACHIEVEMENTS do
		if progression.Achievements[definition.Id] then completed += 1 end
	end
	player:SetAttribute("AchievementCompletedCount", completed)
	player:SetAttribute("EquippedTitle", progression.EquippedTitle or "")
	player:SetAttribute("TitlesHidden", progression.TitlesHidden == true)
end

local function getState(player: Player)
	local progression = PlayerDataService.GetProgression(player)
	if not progression then return nil end
	local achievements = {}
	for _, definition in ACHIEVEMENTS do
		local progress = progression.AchievementProgress[definition.Id] or 0
		local completed = progression.Achievements[definition.Id] == true
		table.insert(achievements, {
			Id=definition.Id, Name=definition.Name, Description=definition.Description,
			Requirement=definition.Requirement, Category=definition.Category,
			TitleId=definition.TitleId, Icon=definition.Icon, Progress=progress,
			Target=definition.Target, Status=if completed then "Completed" elseif progress > 0 then "In Progress" else "Locked",
			BadgeId=getBadgeId(definition.Id),
		})
	end
	local titles = {}
	for _, title in TITLES do
		table.insert(titles, {
			Id=title.Id, Name=title.Name, Icon=title.Icon, Description=title.Description,
			Requirement=title.Requirement, Unlocked=progression.UnlockedTitles[title.Id] == true,
		})
	end
	local progressionTitle = progression.UnlockedTitles["MasterOfMysteries"]
	if progressionTitle and not table.find((function()
		local ids = {}
		for _, title in titles do table.insert(ids, title.Id) end
		return ids
	end)(), "MasterOfMysteries") then
		table.insert(titles, {Id="MasterOfMysteries", Name="Master of Mysteries", Icon="📖", Description="Discover every mystery in all six zones.", Requirement="Discover 100% of all mysteries", Unlocked=true})
	end
	return {
		Achievements=achievements, Titles=titles,
		SelectedAchievements=progression.SelectedAchievements,
		EquippedTitle=progression.EquippedTitle, TitlesHidden=progression.TitlesHidden,
		CompletedCount=player:GetAttribute("AchievementCompletedCount") or 0,
	}
end

local function updateAchievements(player: Player, updates: {{Id: string, Progress: number, Target: number, TitleId: string}}): boolean
	local progression = PlayerDataService.GetProgression(player)
	if not progression then return false end
	local saved, results = PlayerDataService.UpdateAchievementProgressBatch(player, updates)
	if not saved then return false end
	local anyNewCompletion = false
	for id, result in results do
		local previous = progression.AchievementProgress[id] or 0
		if result.NewlyCompleted then
			anyNewCompletion = true
			awardBadge(player, id)
			for _, definition in ACHIEVEMENTS do
				if definition.Id == id then
					achievementEvent:FireClient(player, "Unlocked", {
						Id=definition.Id, Name=definition.Name, Icon=definition.Icon, Title=definition.Name,
					})
					break
				end
			end
		elseif result.Progress > previous then
			achievementEvent:FireClient(player, "Progress", {Id=id, Progress=result.Progress, Target=updates[1].Target})
		end
	end
	if anyNewCompletion then refreshAttributes(player) end
	return true
end

local function updateAchievement(player: Player, achievementId: string, progress: number): boolean
	for _, definition in ACHIEVEMENTS do
		if definition.Id == achievementId then
			return updateAchievements(player, {{
				Id=definition.Id, Progress=progress, Target=definition.Target, TitleId=definition.TitleId,
			}})
		end
	end
	return false
end
function Service.RecordZone(player: Player, zoneName: string)
	local updates = {}
	for _, definition in ACHIEVEMENTS do
		if definition.Zone == zoneName then
			table.insert(updates, {Id=definition.Id, Progress=1, Target=definition.Target, TitleId=definition.TitleId})
		end
	end
	if #updates > 0 then updateAchievements(player, updates) end
end

function Service.RecordCheckpoint(player: Player, checkpointId: number)
	local updates = {}
	for _, definition in ACHIEVEMENTS do
		if definition.Checkpoint then
			table.insert(updates, {
				Id=definition.Id, Progress=math.min(checkpointId, definition.Target),
				Target=definition.Target, TitleId=definition.TitleId,
			})
		end
	end
	if #updates > 0 then updateAchievements(player, updates) end
end

function Service.RecordLonelySoulEncounter(player: Player)
	updateAchievement(player, "lore_first_encounter", 1)
end

function Service.RecordMemoryFragments(player: Player, count: number)
	updateAchievement(player, "lore_memory_fragments", count)
end

function Service.RecordStoryComplete(player: Player)
	updateAchievement(player, "lore_story_complete", 1)
end

function Service.RecordMysteryProgress(player: Player, found: number, total: number)
	local updates = {}
	for _, definition in ACHIEVEMENTS do
		if definition.Id == "mystery_first_discovery" and found > 0 then
			table.insert(updates, {Id=definition.Id, Progress=1, Target=definition.Target, TitleId=definition.TitleId})
		elseif definition.Id == "mystery_all_discovered" and total > 0 then
			table.insert(updates, {Id=definition.Id, Progress=if found >= total then 1 else 0, Target=definition.Target, TitleId=definition.TitleId})
		end
	end
	if #updates > 0 then updateAchievements(player, updates) end
end

function Service.RecordSummit(player: Player)
	updateAchievement(player, "summit_the_winner", 1)
end

local function loadPlayer(player: Player)
	local deadline = os.clock() + 25
	while player.Parent == Players and not PlayerDataService.IsLoaded(player) and os.clock() < deadline do task.wait(0.1) end
	if player.Parent ~= Players or not PlayerDataService.IsLoaded(player) then return end
	refreshAttributes(player)
	local progression = PlayerDataService.GetProgression(player)
	if progression then
		for _, definition in ACHIEVEMENTS do
			if progression.Achievements[definition.Id] then awardBadge(player, definition.Id) end
		end
	end
	local zone = player:GetAttribute("CurrentMountainZone")
	if typeof(zone) == "string" then Service.RecordZone(player, zone) end
	Service.RecordCheckpoint(player, tonumber(player:GetAttribute("CheckpointId")) or 0)
	Service.RecordMemoryFragments(player, tonumber(player:GetAttribute("MemoryFragmentsCollected")) or 0)
	if (tonumber(player:GetAttribute("Summits")) or 0) > 0 then Service.RecordSummit(player) end
	player:GetAttributeChangedSignal("CurrentMountainZone"):Connect(function()
		local value = player:GetAttribute("CurrentMountainZone")
		if typeof(value) == "string" then Service.RecordZone(player, value) end
	end)
	player:GetAttributeChangedSignal("CheckpointId"):Connect(function()
		Service.RecordCheckpoint(player, tonumber(player:GetAttribute("CheckpointId")) or 0)
	end)
	player:GetAttributeChangedSignal("MemoryFragmentsCollected"):Connect(function()
		Service.RecordMemoryFragments(player, tonumber(player:GetAttribute("MemoryFragmentsCollected")) or 0)
	end)
	player:GetAttributeChangedSignal("Summits"):Connect(function()
		if (tonumber(player:GetAttribute("Summits")) or 0) > 0 then Service.RecordSummit(player) end
	end)
end

getState.OnServerInvoke = function(player: Player)
	local deadline = os.clock() + 20
	while player.Parent == Players and not PlayerDataService.IsLoaded(player) and os.clock() < deadline do task.wait(0.1) end
	if not PlayerDataService.IsLoaded(player) then return nil end
	refreshAttributes(player)
	return getState(player)
end

local function rateLimited(player: Player): boolean
	local now = os.clock()
	if now - (actionTimes[player.UserId] or 0) < 0.75 then return true end
	actionTimes[player.UserId] = now
	return false
end

setTracked.OnServerInvoke = function(player: Player, ids: any)
	if rateLimited(player) or typeof(ids) ~= "table" then return false end
	local known = {}
	for _, definition in ACHIEVEMENTS do known[definition.Id] = true end
	local filtered = {}
	local seen = {}
	for _, id in ids do
		if typeof(id) == "string" and known[id] and not seen[id] and #filtered < 3 then
			seen[id] = true
			table.insert(filtered, id)
		end
	end
	local saved = PlayerDataService.SetSelectedAchievements(player, filtered)
	if saved then achievementEvent:FireClient(player, "Tracked", filtered) end
	return saved
end

setTitle.OnServerInvoke = function(player: Player, titleId: any)
	if rateLimited(player) then return false end
	if titleId ~= nil and typeof(titleId) ~= "string" then return false end
	local valid = titleId == nil
	if typeof(titleId) == "string" then
		for _, title in TITLES do if title.Id == titleId then valid = true break end end
	end
	if titleId == "MasterOfMysteries" then valid = true end
	if not valid then return false end
	local saved = PlayerDataService.SetEquippedTitle(player, titleId)
	if saved then refreshAttributes(player) end
	return saved
end

setTitlesHidden.OnServerInvoke = function(player: Player, hidden: any)
	if rateLimited(player) or typeof(hidden) ~= "boolean" then return false end
	local saved = PlayerDataService.SetTitlesHidden(player, hidden)
	if saved then refreshAttributes(player) end
	return saved
end

function Service.Init()
	Players.PlayerAdded:Connect(function(player) task.spawn(loadPlayer, player) end)
	for _, player in Players:GetPlayers() do task.spawn(loadPlayer, player) end
	Players.PlayerRemoving:Connect(function(player)
		actionTimes[player.UserId] = nil
		badgeAttempts[player] = nil
	end)
end

return Service
