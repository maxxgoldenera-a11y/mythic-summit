--!strict
-- Per-player Mystery Journal. World entries are data-driven Studio instances
-- tagged MysteryProximity or MysteryInteractable.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local PlayerDataService = require(script.Parent.PlayerDataService)
local AchievementService = require(script.Parent.AchievementService)

local Service = {}
local VALID_ZONES = {
	["Whispering Forest"]=true, ["Azure Falls"]=true, ["Forgotten Ridge"]=true,
	["Frozen Reverie"]=true, ["Heaven's Edge"]=true, ["Celestial Summit"]=true,
}
local VALID_CATEGORIES = {
	["Hidden Location"]=true, ["Ancient Artifact"]=true, ["Secret Passage"]=true,
	["Environmental Secret"]=true, ["Lonely Soul Memory"]=true, ["Easter Egg"]=true,
}
local entries: {[string]: {[string]: any}} = {}
local entryByInstance: {[Instance]: string} = {}
local lastScan = 0
local lastJournalFetch: {[number]: number} = {}
local SCAN_INTERVAL = 0.35

local remotes = ReplicatedStorage:FindFirstChild("MythicMysteryRemotes") :: Folder?
if not remotes then
	remotes = Instance.new("Folder")
	remotes.Name = "MythicMysteryRemotes"
	remotes.Parent = ReplicatedStorage
end
local getJournal = remotes:FindFirstChild("GetJournal") :: RemoteFunction?
if not getJournal then
	getJournal = Instance.new("RemoteFunction")
	getJournal.Name = "GetJournal"
	getJournal.Parent = remotes
end
local journalEvent = remotes:FindFirstChild("JournalEvent") :: RemoteEvent?
if not journalEvent then
	journalEvent = Instance.new("RemoteEvent")
	journalEvent.Name = "JournalEvent"
	journalEvent.Parent = remotes
end

local function rootOf(player: Player): BasePart?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end

local function partOf(instance: Instance): BasePart?
	if instance:IsA("BasePart") then return instance end
	if instance:IsA("Model") then
		if instance.PrimaryPart then return instance.PrimaryPart end
		return instance:FindFirstChildWhichIsA("BasePart", true)
	end
	return nil
end

local function cleanString(value: any, maxLength: number): string?
	if typeof(value) ~= "string" then return nil end
	local cleaned = string.sub(string.gsub(value, "[%c]", " "), 1, maxLength)
	return if string.match(cleaned, "%S") then cleaned else nil
end

local function progressFor(player: Player)
	local profile = PlayerDataService.GetProgression(player)
	local discovered = if profile then profile.MysteryDiscoveries else {}
	local totalByZone: {[string]: number} = {}
	local foundByZone: {[string]: number} = {}
	local total = 0
	local found = 0
	for _, zone in {"Whispering Forest", "Azure Falls", "Forgotten Ridge", "Frozen Reverie", "Heaven's Edge", "Celestial Summit"} do
		totalByZone[zone] = 0
		foundByZone[zone] = 0
	end
	for id, entry in entries do
		total += 1
		totalByZone[entry.ZoneName] = (totalByZone[entry.ZoneName] or 0) + 1
		if discovered[id] == true then
			found += 1
			foundByZone[entry.ZoneName] = (foundByZone[entry.ZoneName] or 0) + 1
		end
	end
	local zones = {}
	for zone, zoneTotal in totalByZone do
		local zoneFound = foundByZone[zone] or 0
		table.insert(zones, {
			Name=zone, Found=zoneFound, Total=zoneTotal,
			Percent=if zoneTotal > 0 then math.floor((zoneFound / zoneTotal) * 100 + 0.5) else 0,
			Complete=zoneTotal > 0 and zoneFound >= zoneTotal,
		})
	end
	table.sort(zones, function(a, b)
		local order = {["Whispering Forest"]=1, ["Azure Falls"]=2, ["Forgotten Ridge"]=3, ["Frozen Reverie"]=4, ["Heaven's Edge"]=5, ["Celestial Summit"]=6}
		return order[a.Name] < order[b.Name]
	end)
	return discovered, zones, found, total
end

local function makeEntry(instance: Instance, mode: string)
	local id = cleanString(instance:GetAttribute("MysteryId"), 80)
	local zone = cleanString(instance:GetAttribute("ZoneName"), 40)
	local category = cleanString(instance:GetAttribute("Category"), 40)
	local part = partOf(instance)
	if not id or not zone or not category or not part or not VALID_ZONES[zone] or not VALID_CATEGORIES[category] then
		warn("MYTHIC SUMMIT: invalid Mystery Journal entry:", instance:GetFullName())
		return
	end
	if entries[id] and entries[id].Instance ~= instance then
		warn("MYTHIC SUMMIT: duplicate MysteryId:", id)
		return
	end
	local radius = tonumber(instance:GetAttribute("DiscoveryRadius")) or 10
	if radius ~= radius or radius == math.huge or radius == -math.huge then radius = 10 end
	radius = math.clamp(radius, 4, 24)
	local entry = {
		Id=id,
		ZoneName=zone,
		Category=category,
		DisplayName=cleanString(instance:GetAttribute("DisplayName"), 80) or "Unknown Mystery",
		Description=cleanString(instance:GetAttribute("Description"), 400) or "",
		ImageId=cleanString(instance:GetAttribute("ImageId"), 120) or "",
		DiscoveryMode=mode,
		Radius=radius,
		Instance=instance,
		Part=part,
	}
	entries[id] = entry
	entryByInstance[instance] = id
	if mode == "Interact" then
		local prompt = part:FindFirstChild("MysteryDiscoverPrompt") :: ProximityPrompt?
		if not prompt then
			prompt = Instance.new("ProximityPrompt")
			prompt.Name = "MysteryDiscoverPrompt"
			prompt.ActionText = "Discover"
			prompt.ObjectText = "Mystery"
			prompt.MaxActivationDistance = radius
			prompt.RequiresLineOfSight = false
			prompt.HoldDuration = 0
			prompt.Parent = part
		end
		if prompt:GetAttribute("MysteryPromptConnected") ~= true then
			prompt:SetAttribute("MysteryPromptConnected", true)
			prompt.Triggered:Connect(function(player)
				Service.Discover(player, id, true)
			end)
		end
	end
end

local function removeEntry(instance: Instance)
	local id = entryByInstance[instance]
	if not id then return end
	entryByInstance[instance] = nil
	if entries[id] and entries[id].Instance == instance then entries[id] = nil end
	local part = partOf(instance)
	local prompt = part and part:FindFirstChild("MysteryDiscoverPrompt")
	if prompt and prompt:IsA("ProximityPrompt") then prompt:Destroy() end
end

function Service.Discover(player: Player, mysteryId: string, interaction: boolean): boolean
	local entry = entries[mysteryId]
	if not entry or not PlayerDataService.IsLoaded(player) then return false end
	if interaction and entry.DiscoveryMode ~= "Interact" then return false end
	if not interaction and entry.DiscoveryMode ~= "Proximity" then return false end
	local root = rootOf(player)
	if not root or (root.Position - entry.Part.Position).Magnitude > entry.Radius + 2 then return false end
	local saved, firstDiscovery = PlayerDataService.SetMysteryDiscovered(player, mysteryId)
	if not saved or not firstDiscovery then return false end
	local discovered, zones, found, total = progressFor(player)
	local zoneComplete = false
	for _, zone in zones do
		if zone.Name == entry.ZoneName then
			zoneComplete = zone.Complete
			break
		end
	end
	local globalComplete = total > 0 and found >= total
	AchievementService.RecordMysteryProgress(player, found, total)
	journalEvent:FireClient(player, "Discovered", {
		Id=mysteryId, Name=entry.DisplayName, Description=entry.Description,
		Category=entry.Category, ZoneName=entry.ZoneName, ImageId=entry.ImageId,
		ZoneComplete=zoneComplete, GlobalComplete=globalComplete,
	})
	if zoneComplete then journalEvent:FireClient(player, "ZoneComplete", {ZoneName=entry.ZoneName}) end
	if globalComplete then journalEvent:FireClient(player, "GlobalComplete", {TitleId="MasterOfMysteries"}) end
	return true
end

getJournal.OnServerInvoke = function(player: Player)
	local now = os.clock()
	if now - (lastJournalFetch[player.UserId] or 0) < 0.75 then return nil end
	lastJournalFetch[player.UserId] = now
	local deadline = os.clock() + 20
	while player.Parent == Players and not PlayerDataService.IsLoaded(player) and os.clock() < deadline do
		task.wait(0.1)
	end
	if not PlayerDataService.IsLoaded(player) then return nil end
	local discovered, zones, found, total = progressFor(player)
	local result = {}
	for id, entry in entries do
		local isDiscovered = discovered[id] == true
		table.insert(result, {
			Id=id,
			ZoneName=entry.ZoneName,
			Category=entry.Category,
			Discovered=isDiscovered,
			Name=if isDiscovered then entry.DisplayName else nil,
			Description=if isDiscovered then entry.Description else nil,
			ImageId=if isDiscovered then entry.ImageId else nil,
		})
	end
	table.sort(result, function(a, b)
		if a.ZoneName == b.ZoneName then return a.Id < b.Id end
		return a.ZoneName < b.ZoneName
	end)
	local totalPercent = if total > 0 then math.floor((found / total) * 100 + 0.5) else 0
	AchievementService.RecordMysteryProgress(player, found, total)
	local progression = PlayerDataService.GetProgression(player)
	return {Entries=result, Zones=zones, Found=found, Total=total, TotalPercent=totalPercent, StoryArchive=progression and progression.StoryArchive or {}, Categories={
		"Hidden Location", "Ancient Artifact", "Secret Passage",
		"Environmental Secret", "Lonely Soul Memory", "Easter Egg",
	}}
end

local function createBook(player: Player)
	local starterGear = player:WaitForChild("StarterGear", 10)
	local backpack = player:WaitForChild("Backpack", 10)
	if not starterGear or not backpack then return end
	if not starterGear:FindFirstChild("Mystery Journal") then
		local tool = Instance.new("Tool")
		tool.Name = "Mystery Journal"
		tool.ToolTip = "Open your MYTHIC SUMMIT Mystery Journal."
		tool.RequiresHandle = false
		tool.CanBeDropped = false
		tool.Parent = starterGear
	end
	if not backpack:FindFirstChild("Mystery Journal") then
		local template = starterGear:FindFirstChild("Mystery Journal")
		if template and template:IsA("Tool") then template:Clone().Parent = backpack end
	end
end

function Service.Init()
	for _, instance in CollectionService:GetTagged("MysteryProximity") do makeEntry(instance, "Proximity") end
	for _, instance in CollectionService:GetTagged("MysteryInteractable") do makeEntry(instance, "Interact") end
	CollectionService:GetInstanceAddedSignal("MysteryProximity"):Connect(function(instance) makeEntry(instance, "Proximity") end)
	CollectionService:GetInstanceAddedSignal("MysteryInteractable"):Connect(function(instance) makeEntry(instance, "Interact") end)
	CollectionService:GetInstanceRemovedSignal("MysteryProximity"):Connect(removeEntry)
	CollectionService:GetInstanceRemovedSignal("MysteryInteractable"):Connect(removeEntry)
	local function setupBook(player: Player)
		task.spawn(function()
			local backpack = player:WaitForChild("Backpack", 10)
			player:WaitForChild("StarterGear", 10)
			if not backpack then return end
			backpack.ChildAdded:Connect(function(child)
				if child.Name ~= "Mystery Journal" or not child:IsA("Tool") then return end
				for _, existing in backpack:GetChildren() do
					if existing ~= child and existing:IsA("Tool") and existing.Name == "Mystery Journal" then
						child:Destroy()
						return
					end
				end
			end)
			createBook(player)
		end)
	end
	Players.PlayerAdded:Connect(setupBook)
	for _, player in Players:GetPlayers() do setupBook(player) end
	Players.PlayerRemoving:Connect(function(player) lastJournalFetch[player.UserId] = nil end)
	RunService.Heartbeat:Connect(function()
		local now = os.clock()
		if now - lastScan < SCAN_INTERVAL then return end
		lastScan = now
		for id, entry in entries do
			if entry.DiscoveryMode ~= "Proximity" or not entry.Instance.Parent then continue end
			for _, player in Players:GetPlayers() do
				if not PlayerDataService.IsLoaded(player) then continue end
				if player:GetAttribute("CurrentMountainZone") ~= entry.ZoneName then continue end
				local root = rootOf(player)
				if root and entry.Part.Parent and (root.Position - entry.Part.Position).Magnitude <= entry.Radius then
					Service.Discover(player, id, false)
				end
			end
		end
	end)
end

return Service
