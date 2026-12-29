--!strict
-- Server-authoritative achievements and title collection.
-- Progress is derived from server-owned attributes and durable profile counters.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local PlayerDataService = require(script.Parent.PlayerDataService)

local Service = {}
local definitions = {
	explore_whispering_forest = {Name="Whispering Forest Explorer", Description="Discover the Whispering Forest.", Title="Forest Explorer"},
	explore_azure_falls = {Name="Azure Falls Explorer", Description="Discover Azure Falls.", Title="Waterfall Wanderer"},
	explore_forgotten_ridge = {Name="Forgotten Ridge Explorer", Description="Discover Forgotten Ridge.", Title="Ridge Seeker"},
	explore_frozen_reverie = {Name="Frozen Reverie Explorer", Description="Discover Frozen Reverie.", Title="Frostbound"},
	explore_heavens_edge = {Name="Heaven's Edge Explorer", Description="Discover Heaven's Edge.", Title="Sky Explorer"},
	explore_celestial_summit = {Name="Celestial Summit Explorer", Description="Discover Celestial Summit.", Title="Cloudwalker"},
	climb_whispering_forest = {Name="Forest Trail Complete", Description="Complete the Whispering Forest climb.", Title="Trailblazer"},
	climb_azure_falls = {Name="Azure Falls Complete", Description="Complete the Azure Falls climb.", Title="Falls Climber"},
	climb_forgotten_ridge = {Name="Forgotten Ridge Complete", Description="Complete the Forgotten Ridge climb.", Title="Ridgewalker"},
	climb_frozen_reverie = {Name="Frozen Reverie Complete", Description="Complete the Frozen Reverie climb.", Title="Icebreaker"},
	climb_heavens_edge = {Name="Heaven's Edge Complete", Description="Complete the Heaven's Edge climb.", Title="Edgewalker"},
	climb_celestial_summit = {Name="Celestial Summit Complete", Description="Complete the final climb.", Title="Summit Ascender"},
	first_memory = {Name="A Faint Echo", Description="Discover your first Lonely Soul memory.", Title="Echo Seeker"},
	six_memories = {Name="The Whole Story", Description="Discover all six Lonely Soul memories.", Title="Memory Keeper"},
	lonely_soul_epilogue = {Name="The Last Light", Description="Complete the optional Lonely Soul epilogue.", Title="Lightbearer"},
	first_mystery = {Name="Curiosity Awakened", Description="Discover your first Mystery Journal entry.", Title=""},
	all_mysteries = {Name="Master of Mysteries", Description="Discover every mystery across all six zones.", Title=""},
	first_summit = {Name="First Summit", Description="Complete the mountain once.", Title="Summiteer"},
}
local categoryByAchievement = {
	explore_whispering_forest="Exploration", explore_azure_falls="Exploration", explore_forgotten_ridge="Exploration",
	explore_frozen_reverie="Exploration", explore_heavens_edge="Exploration", explore_celestial_summit="Exploration",
	climb_whispering_forest="Climbing Progress", climb_azure_falls="Climbing Progress", climb_forgotten_ridge="Climbing Progress",
	climb_frozen_reverie="Climbing Progress", climb_heavens_edge="Climbing Progress", climb_celestial_summit="Climbing Progress",
	first_memory="Lonely Soul & Lore", six_memories="Lonely Soul & Lore", lonely_soul_epilogue="Lonely Soul & Lore",
	first_mystery="Mystery Journal", all_mysteries="Mystery Journal", first_summit="Summit Completion",
}
local order = {
	"explore_whispering_forest","explore_azure_falls","explore_forgotten_ridge","explore_frozen_reverie","explore_heavens_edge","explore_celestial_summit",
	"climb_whispering_forest","climb_azure_falls","climb_forgotten_ridge","climb_frozen_reverie","climb_heavens_edge","climb_celestial_summit",
	"first_memory","six_memories","lonely_soul_epilogue","first_mystery","all_mysteries","first_summit",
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
	local memories = tonumber(player:GetAttribute("MemoryFragmentsCollected")) or 0
	local mysteriesFound = tonumber(player:GetAttribute("MysteriesDiscovered")) or 0
	local mysteriesTotal = tonumber(player:GetAttribute("MysteriesTotal")) or 0
	local summits = profile.Summits

	-- Exploration: first entry into each of the six zones.
	if checkpoint >= 1 then unlock(player, "explore_whispering_forest") end
	if checkpoint >= 4 then unlock(player, "explore_azure_falls") end
	if checkpoint >= 7 then unlock(player, "explore_forgotten_ridge") end
	if checkpoint >= 10 then unlock(player, "explore_frozen_reverie") end
	if checkpoint >= 13 then unlock(player, "explore_heavens_edge") end
	if checkpoint >= 17 then unlock(player, "explore_celestial_summit") end

	-- Climbing Progress: complete each zone's checkpoint segment.
	if checkpoint >= 3 then unlock(player, "climb_whispering_forest") end
	if checkpoint >= 6 then unlock(player, "climb_azure_falls") end
	if checkpoint >= 9 then unlock(player, "climb_forgotten_ridge") end
	if checkpoint >= 12 then unlock(player, "climb_frozen_reverie") end
	if checkpoint >= 16 then unlock(player, "climb_heavens_edge") end
	if checkpoint >= 18 then unlock(player, "climb_celestial_summit") end

	-- Lonely Soul & Lore.
	if memories >= 1 then unlock(player, "first_memory") end
	if memories >= 6 then unlock(player, "six_memories") end
	if player:GetAttribute("LonelySoulEpilogueCompleted") == true then unlock(player, "lonely_soul_epilogue") end

	-- Mystery Journal achievements grant no extra reward; the 100% title is the sole Journal reward.
	if mysteriesFound >= 1 then unlock(player, "first_mystery") end
	if mysteriesTotal > 0 and mysteriesFound >= mysteriesTotal then unlock(player, "all_mysteries") end

	-- Summit Completion.
	if summits >= 1 then unlock(player, "first_summit") end
end

getCatalog.OnServerInvoke = function(player: Player)
	if not PlayerDataService.IsLoaded(player) then return nil end
	local profile = PlayerDataService.GetProfile(player)
	if not profile then return nil end
	local result = {}
	for _, id in order do
		local item = definitions[id]
		table.insert(result, {
			Id=id, Name=item.Name, Description=item.Description, Title=item.Title, Category=categoryByAchievement[id], Kind="Achievement",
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
		for _, attribute in {"CheckpointId","Summits","BestTimeMs","MemoryFragmentsCollected","WindrunnerBootsOwned","LonelySoulEpilogueCompleted","TitleCollectionUpdatedAt","MysteriesDiscovered","MysteriesTotal","MysteriesPercent"} do watch(attribute) end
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
