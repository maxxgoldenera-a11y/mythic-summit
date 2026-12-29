--!strict
-- Server-authoritative achievements and title collection.
-- Progress is derived from server-owned attributes and durable profile counters.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local PlayerDataService = require(script.Parent.PlayerDataService)

local Service = {}
local definitions = {
	first_checkpoint = {Name="First Steps", Description="Reach your first checkpoint.", Title="Trailwalker"},
	whispering_forest = {Name="Into the Forest", Description="Complete Whispering Forest.", Title="Forestbound"},
	azure_falls = {Name="Beyond the Falls", Description="Complete Azure Falls.", Title="Waterway"},
	forgotten_ridge = {Name="Forgotten No More", Description="Complete Forgotten Ridge.", Title="Wayfinder"},
	frozen_reverie = {Name="Cold Resolve", Description="Complete Frozen Reverie.", Title="Frostwalker"},
	heavens_edge = {Name="Heaven's Edge", Description="Reach the final refuge.", Title="Skybound"},
	celestial_summit = {Name="Beyond the Clouds", Description="Reach Celestial Summit.", Title="Summit Seeker"},
	first_summit = {Name="First Summit", Description="Complete the mountain once.", Title="Summiteer"},
	five_summits = {Name="Getting Your Bearings", Description="Complete five expeditions.", Title="Pathfinder"},
	ten_summits = {Name="Mountain Regular", Description="Complete ten expeditions.", Title="Highlander"},
	twenty_five_summits = {Name="A Familiar View", Description="Complete 25 expeditions.", Title="Peak Regular"},
	hundred_summits = {Name="One Hundred Horizons", Description="Complete 100 expeditions.", Title="Everest Soul"},
	first_memory = {Name="A Faint Echo", Description="Discover a Memory Fragment.", Title="Echo Seeker"},
	three_memories = {Name="Pieces of the Past", Description="Discover three Memory Fragments.", Title="Memory Keeper"},
	six_memories = {Name="The Whole Story", Description="Discover all six Memory Fragments.", Title="Eternal Witness"},
	personal_best = {Name="Against Your Best", Description="Set a personal best on a valid expedition.", Title="Quickstep"},
	windrunner = {Name="Wind at Your Heels", Description="Equip the Windrunner Boots.", Title="Windrunner"},
	lonely_soul_epilogue = {Name="The Last Light", Description="Complete the optional Lonely Soul epilogue.", Title="Lightbearer"},
}
local order = {
	"first_checkpoint","whispering_forest","azure_falls","forgotten_ridge","frozen_reverie","heavens_edge","celestial_summit",
	"first_summit","five_summits","ten_summits","twenty_five_summits","hundred_summits",
	"first_memory","three_memories","six_memories","personal_best","windrunner","lonely_soul_epilogue",
}
local remotes = ReplicatedStorage:FindFirstChild("MythicAchievementRemotes") or Instance.new("Folder")
remotes.Name = "MythicAchievementRemotes"
remotes.Parent = ReplicatedStorage
local unlockedEvent = remotes:FindFirstChild("Unlocked") or Instance.new("RemoteEvent")
unlockedEvent.Name = "Unlocked"
unlockedEvent.Parent = remotes
local equipEvent = remotes:FindFirstChild("EquipTitle") or Instance.new("RemoteEvent")
equipEvent.Name = "EquipTitle"
equipEvent.Parent = remotes
local getCatalog = remotes:FindFirstChild("GetCatalog") or Instance.new("RemoteFunction")
getCatalog.Name = "GetCatalog"
getCatalog.Parent = remotes

local function updateOverheadTitle(player: Player, title: string)
	local character = player.Character
	local head = character and character:FindFirstChild("Head")
	if not head or not head:IsA("BasePart") then return end
	local existing = head:FindFirstChild("MythicEquippedTitle")
	if existing then existing:Destroy() end
	if title == "" then return end
	local billboard = Instance.new("BillboardGui")
	billboard.Name = "MythicEquippedTitle"
	billboard.Size = UDim2.fromOffset(220, 28)
	billboard.StudsOffset = Vector3.new(0, 3.35, 0)
	billboard.AlwaysOnTop = false
	billboard.MaxDistance = 90
	billboard.Adornee = head
	billboard.Parent = head
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Text = title
	label.TextColor3 = Color3.fromRGB(183, 243, 107)
	label.TextStrokeTransparency = 0.35
	label.Font = Enum.Font.GothamBold
	label.TextScaled = true
	label.Parent = billboard
end

local function publish(player: Player)
	local profile = PlayerDataService.GetProfile(player)
	if not profile then return end
	local owned = {}
	for id in profile.Achievements do table.insert(owned, id) end
	table.sort(owned)
	player:SetAttribute("AchievementCount", #owned)
	player:SetAttribute("EquippedTitle", profile.EquippedTitle)
	updateOverheadTitle(player, profile.EquippedTitle)
end

local function unlock(player: Player, id: string)
	local definition = definitions[id]
	if not definition then return end
	local profile = PlayerDataService.GetProfile(player)
	if not profile or profile.Achievements[id] == true then return end
	local newlyUnlocked = PlayerDataService.UnlockAchievement(player, id, definition.Title)
	if newlyUnlocked then
		publish(player)
		unlockedEvent:FireClient(player, id, definition.Name, definition.Title)
	end
end

local function evaluate(player: Player)
	if not PlayerDataService.IsLoaded(player) then return end
	local profile = PlayerDataService.GetProfile(player)
	if not profile then return end
	local checkpoint = tonumber(player:GetAttribute("CheckpointId")) or 0
	local summits = profile.Summits
	local memories = tonumber(player:GetAttribute("MemoryFragmentsCollected")) or 0
	if checkpoint >= 1 then unlock(player, "first_checkpoint") end
	if checkpoint >= 3 then unlock(player, "whispering_forest") end
	if checkpoint >= 6 then unlock(player, "azure_falls") end
	if checkpoint >= 9 then unlock(player, "forgotten_ridge") end
	if checkpoint >= 12 then unlock(player, "frozen_reverie") end
	if checkpoint >= 16 then unlock(player, "heavens_edge") end
	if checkpoint >= 18 then unlock(player, "celestial_summit") end
	if summits >= 1 then unlock(player, "first_summit") end
	if summits >= 5 then unlock(player, "five_summits") end
	if summits >= 10 then unlock(player, "ten_summits") end
	if summits >= 25 then unlock(player, "twenty_five_summits") end
	if summits >= 100 then unlock(player, "hundred_summits") end
	if memories >= 1 then unlock(player, "first_memory") end
	if memories >= 3 then unlock(player, "three_memories") end
	if memories >= 6 then unlock(player, "six_memories") end
	if (tonumber(player:GetAttribute("BestTimeMs")) or 0) > 0 then unlock(player, "personal_best") end
	if player:GetAttribute("WindrunnerBootsOwned") == true then unlock(player, "windrunner") end
	if player:GetAttribute("LonelySoulEpilogueCompleted") == true then unlock(player, "lonely_soul_epilogue") end
end

getCatalog.OnServerInvoke = function(player: Player)
	if not PlayerDataService.IsLoaded(player) then return nil end
	local profile = PlayerDataService.GetProfile(player)
	if not profile then return nil end
	local result = {}
	for _, id in order do
		local item = definitions[id]
		table.insert(result, {
			Id=id, Name=item.Name, Description=item.Description, Title=item.Title, Kind="Achievement",
			Unlocked=profile.Achievements[id] == true,
			Equipped=profile.EquippedTitle == item.Title,
		})
	end
	table.insert(result, {
		Id="master_of_mysteries", Name="Master of Mysteries",
		Description="Discover every registered mystery across all six zones.",
		Title="Master of Mysteries", Kind="SpecialTitle",
		Unlocked=profile.OwnedTitles["Master of Mysteries"] == true,
		Equipped=profile.EquippedTitle == "Master of Mysteries",
	})
	return result
end

equipEvent.OnServerEvent:Connect(function(player: Player, title: any)
	if typeof(title) ~= "string" or #title > 32 or not PlayerDataService.IsLoaded(player) then return end
	if title == "" then
		PlayerDataService.EquipTitle(player, "")
		publish(player)
		return
	end
	local profile = PlayerDataService.GetProfile(player)
	if not profile or profile.OwnedTitles[title] ~= true then return end
	if PlayerDataService.EquipTitle(player, title) then publish(player) end
end)

function Service.Init()
	local function setup(player: Player)
		player.CharacterAdded:Connect(function()
			task.defer(function()
				if player.Parent == Players then
					local profile = PlayerDataService.GetProfile(player)
					if profile then updateOverheadTitle(player, profile.EquippedTitle) end
				end
			end)
		end)
		local function watch(attribute: string)
			player:GetAttributeChangedSignal(attribute):Connect(function() task.defer(evaluate, player) end)
		end
		for _, attribute in {"CheckpointId","Summits","BestTimeMs","MemoryFragmentsCollected","WindrunnerBootsOwned","LonelySoulEpilogueCompleted","TitleCollectionUpdatedAt"} do watch(attribute) end
		task.spawn(function()
			for _ = 1, 60 do
				if player.Parent ~= Players then return end
				if PlayerDataService.IsLoaded(player) then
					publish(player)
					evaluate(player)
					return
				end
				task.wait(0.5)
			end
		end)
	end
	Players.PlayerAdded:Connect(setup)
	for _, player in Players:GetPlayers() do setup(player) end
end

return Service
