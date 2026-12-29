--!strict
-- Data-driven six-zone Mystery Journal. Content stays in ServerStorage until discovered.
-- Counts are derived from registered world entries; no arbitrary per-zone quota is assumed.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local CollectionService = game:GetService("CollectionService")

local PlayerDataService = require(script.Parent.PlayerDataService)

local Service = {}
local ZONES = {
	{Id="whispering_forest", Name="Whispering Forest"},
	{Id="azure_falls", Name="Azure Falls"},
	{Id="forgotten_ridge", Name="Forgotten Ridge"},
	{Id="frozen_reverie", Name="Frozen Reverie"},
	{Id="heavens_edge", Name="Heaven's Edge"},
	{Id="celestial_summit", Name="Celestial Summit"},
}
local ZONE_NAMES: {[string]: boolean} = {}
for _, zone in ZONES do ZONE_NAMES[zone.Name] = true end
local CATEGORIES = {
	"Hidden Location",
	"Ancient Artifact",
	"Secret Passage",
	"Environmental Secret",
	"Lonely Soul Memory",
	"Easter Egg",
}
local CATEGORY_SET: {[string]: boolean} = {}
for _, category in CATEGORIES do CATEGORY_SET[category] = true end

type Mystery = {
	Id: string,
	Zone: string,
	Category: string,
	Mode: string,
	Part: BasePart,
	Prompt: ProximityPrompt?,
	Name: string,
	Description: string,
	Illustration: string,
}
local mysteries: {[string]: Mystery} = {}
local connections: {[Instance]: RBXScriptConnection} = {}
local touchDebounce: {[number]: {[string]: number}} = {}
local catalogRequestAt: {[number]: number} = {}
local contentFolder: Folder
local remotes: Folder
local getCatalog: RemoteFunction
local discoveredEvent: RemoteEvent
local titleEvent: RemoteEvent

local function safeAssetId(value: string): boolean
	return string.match(value, "^rbxassetid://%d+$") ~= nil
end

local function getContent(id: string): (string?, string?, string?)
	local folder = contentFolder:FindFirstChild(id)
	if not folder or not folder:IsA("Folder") then return nil, nil, nil end
	local name = folder:FindFirstChild("Name")
	local description = folder:FindFirstChild("Description")
	local illustration = folder:FindFirstChild("Illustration")
	if not name or not name:IsA("StringValue")
		or not description or not description:IsA("StringValue")
		or not illustration or not illustration:IsA("StringValue") then return nil, nil, nil end
	if #name.Value < 1 or #name.Value > 64 or #description.Value < 1 or #description.Value > 360
		or not safeAssetId(illustration.Value) then return nil, nil, nil end
	return name.Value, description.Value, illustration.Value
end

local function playerNear(player: Player, part: BasePart, distance: number): boolean
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	return root ~= nil and root:IsA("BasePart") and humanoid ~= nil and humanoid.Health > 0
		and (root.Position - part.Position).Magnitude <= distance
end

local function getCounts(profile: any)
	local zones = {}
	local totalCount, totalDiscovered = 0, 0
	for _, zone in ZONES do
		local items = {}
		local discoveredCount = 0
		for _, mystery in mysteries do
			if mystery.Zone == zone.Name then
				totalCount += 1
				local discovered = profile.MysteryDiscoveries[mystery.Id] == true
				if discovered then
					discoveredCount += 1
					totalDiscovered += 1
					table.insert(items, {
						Id=mystery.Id, Category=mystery.Category, Discovered=true,
						Name=mystery.Name, Description=mystery.Description, Illustration=mystery.Illustration,
					})
				else
					-- Locked entries deliberately omit their names, descriptions, and images.
					table.insert(items, {Id=mystery.Id, Category=mystery.Category, Discovered=false, Silhouette=true})
				end
			end
		end
		table.sort(items, function(a, b) return a.Id < b.Id end)
		table.insert(zones, {
			Id=zone.Id, Name=zone.Name, Discovered=discoveredCount, Total=#items,
			Percent=if #items > 0 then math.floor(discoveredCount / #items * 100) else 0,
			Items=items,
		})
	end
	return zones, totalCount, totalDiscovered
end

local function publishProgress(player: Player)
	local profile = PlayerDataService.GetProfile(player)
	if not profile then return end
	local _zones, total, discovered = getCounts(profile)
	player:SetAttribute("MysteriesDiscovered", discovered)
	player:SetAttribute("MysteriesTotal", total)
	player:SetAttribute("MysteriesPercent", if total > 0 then math.floor(discovered / total * 100) else 0)
	if total > 0 and discovered == total and profile.OwnedTitles["Master of Mysteries"] ~= true then
		if PlayerDataService.GrantSpecialTitle(player, "Master of Mysteries") then
			titleEvent:FireClient(player, "Master of Mysteries")
		end
	end
end

local function discover(player: Player, mystery: Mystery)
	if not PlayerDataService.IsLoaded(player) or not playerNear(player, mystery.Part,
		if mystery.Prompt then mystery.Prompt.MaxActivationDistance + 4 else math.max(12, mystery.Part.Size.Magnitude / 2 + 6)) then
		return
	end
	local now = os.clock()
	touchDebounce[player.UserId] = touchDebounce[player.UserId] or {}
	if now - (touchDebounce[player.UserId][mystery.Id] or 0) < 1.5 then return end
	touchDebounce[player.UserId][mystery.Id] = now
	local newlyDiscovered = PlayerDataService.DiscoverMystery(player, mystery.Id)
	if not newlyDiscovered then
		publishProgress(player)
		return
	end
	publishProgress(player)
	discoveredEvent:FireClient(player, mystery.Id, mystery.Name, mystery.Zone, mystery.Category)
end

local function register(instance: Instance)
	if connections[instance] then return end
	if not instance:IsA("BasePart") then
		warn("MYTHIC SUMMIT: MysteryDiscovery tag must be on a BasePart:", instance:GetFullName())
		return
	end
	local id = instance:GetAttribute("MysteryId")
	local zone = instance:GetAttribute("MysteryZone")
	local category = instance:GetAttribute("MysteryCategory")
	local mode = instance:GetAttribute("DiscoveryMode")
	if typeof(id) ~= "string" or #id < 1 or #id > 64 or not string.match(id, "^[%w_%-]+$")
		or typeof(zone) ~= "string" or not ZONE_NAMES[zone]
		or typeof(category) ~= "string" or not CATEGORY_SET[category]
		or (mode ~= "Proximity" and mode ~= "Interact") then
		warn("MYTHIC SUMMIT: invalid MysteryDiscovery attributes:", instance:GetFullName())
		return
	end
	if mysteries[id] then
		warn("MYTHIC SUMMIT: duplicate MysteryId:", id)
		return
	end
	local name, description, illustration = getContent(id)
	if not name or not description or not illustration then
		warn("MYTHIC SUMMIT: mystery content missing or invalid in ServerStorage/MysteryDiscoveryContent:", id)
		return
	end
	local prompt: ProximityPrompt? = nil
	if mode == "Interact" then
		local found = instance:FindFirstChildWhichIsA("ProximityPrompt")
		if not found then
			warn("MYTHIC SUMMIT: Interact mystery requires a ProximityPrompt:", id)
			return
		end
		prompt = found
	end
	local mystery: Mystery = {
		Id=id, Zone=zone, Category=category, Mode=mode, Part=instance,
		Prompt=prompt, Name=name, Description=description, Illustration=illustration,
	}
	mysteries[id] = mystery
	if prompt then
		connections[instance] = prompt.Triggered:Connect(function(player)
			discover(player, mystery)
		end)
	else
		connections[instance] = instance.Touched:Connect(function(hit)
			local character = hit:FindFirstAncestorOfClass("Model")
			local player = character and Players:GetPlayerFromCharacter(character)
			if player and player.Character == character then discover(player, mystery) end
		end)
	end
end

function Service.Init()
	contentFolder = ServerStorage:FindFirstChild("MysteryDiscoveryContent") or Instance.new("Folder")
	contentFolder.Name = "MysteryDiscoveryContent"
	contentFolder.Parent = ServerStorage
	remotes = ReplicatedStorage:FindFirstChild("MysteryDiscoveryRemotes") or Instance.new("Folder")
	remotes.Name = "MysteryDiscoveryRemotes"
	remotes.Parent = ReplicatedStorage
	getCatalog = remotes:FindFirstChild("GetCatalog") or Instance.new("RemoteFunction")
	getCatalog.Name = "GetCatalog"
	getCatalog.Parent = remotes
	discoveredEvent = remotes:FindFirstChild("Discovered") or Instance.new("RemoteEvent")
	discoveredEvent.Name = "Discovered"
	discoveredEvent.Parent = remotes
	titleEvent = remotes:FindFirstChild("TitleUnlocked") or Instance.new("RemoteEvent")
	titleEvent.Name = "TitleUnlocked"
	titleEvent.Parent = remotes

	getCatalog.OnServerInvoke = function(player: Player)
		-- Catalog reads are served from the in-memory profile/registry, but still
		-- rate-limit RemoteFunction calls to prevent cheap request flooding.
		local now = os.clock()
		if now - (catalogRequestAt[player.UserId] or 0) < 1 then return nil end
		catalogRequestAt[player.UserId] = now
		local profile = PlayerDataService.GetProfile(player)
		if not profile then return nil end
		local zones, total, discovered = getCounts(profile)
		return {
			Zones=zones, Categories=CATEGORIES, Total=total, Discovered=discovered,
			Percent=if total > 0 then math.floor(discovered / total * 100) else 0,
			MasterTitleUnlocked=profile.OwnedTitles["Master of Mysteries"] == true,
		}
	end

	for _, instance in CollectionService:GetTagged("MysteryDiscovery") do register(instance) end
	CollectionService:GetInstanceAddedSignal("MysteryDiscovery"):Connect(register)
	CollectionService:GetInstanceRemovedSignal("MysteryDiscovery"):Connect(function(instance)
		local connection = connections[instance]
		if connection then connection:Disconnect() end
		connections[instance] = nil
		if instance:IsA("BasePart") then
			local id = instance:GetAttribute("MysteryId")
			if typeof(id) == "string" and mysteries[id] and mysteries[id].Part == instance then mysteries[id] = nil end
		end
	end)

	local function setup(player: Player)
		task.spawn(function()
			for _ = 1, 60 do
				if player.Parent ~= Players then return end
				if PlayerDataService.IsLoaded(player) then publishProgress(player); return end
				task.wait(0.5)
			end
		end)
	end
	Players.PlayerAdded:Connect(setup)
	for _, player in Players:GetPlayers() do setup(player) end
	Players.PlayerRemoving:Connect(function(player)
		touchDebounce[player.UserId] = nil
		catalogRequestAt[player.UserId] = nil
	end)
end

return Service
