--!strict
-- Optional Base Camp activities and informational NPCs.
-- Studio supplies tagged models/parts and approved audio/animation assets.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Service = {}
local promptConnections: {[Instance]: RBXScriptConnection} = {}
local GUITAR_ANIMATION_ID = 0

local DIALOGUE = {
	MountainKeeper = {
		Title = "Mountain Keeper",
		Lines = {"Welcome to MYTHIC SUMMIT.", "Follow the checkpoints and take your time. The mountain rewards patience."},
	},
	MountainGuide = {
		Title = "Mountain Guide",
		Lines = {"Six zones lie between Base Camp and Celestial Summit.", "Watch the route, read each obstacle, and use checkpoints to continue your climb."},
	},
	EquipmentManager = {
		Title = "Equipment Manager",
		Lines = {"Windrunner Boots are available to every climber.", "Equip them from your inventory when you are ready to move."},
	},
	CampCaretaker = {
		Title = "Camp Caretaker",
		Lines = {"Take a rest by the fire before your climb.", "The camp is always here when you need a quiet moment."},
	},
}

local remotes = ReplicatedStorage:FindFirstChild("MythicHubRemotes") :: Folder?
if not remotes then
	remotes = Instance.new("Folder")
	remotes.Name = "MythicHubRemotes"
	remotes.Parent = ReplicatedStorage
end
local dialogueRemote = remotes:FindFirstChild("Dialogue") :: RemoteEvent?
if not dialogueRemote then
	dialogueRemote = Instance.new("RemoteEvent")
	dialogueRemote.Name = "Dialogue"
	dialogueRemote.Parent = remotes
end
local noticeRemote = remotes:FindFirstChild("Notice") :: RemoteEvent?
if not noticeRemote then
	noticeRemote = Instance.new("RemoteEvent")
	noticeRemote.Name = "Notice"
	noticeRemote.Parent = remotes
end

local function rootOf(player: Player): BasePart?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end

local function attachPrompt(instance: Instance, tag: string)
	if promptConnections[instance] then return end
	local part: BasePart? = nil
	if instance:IsA("BasePart") then part = instance
	elseif instance:IsA("Model") then
		local head = instance:FindFirstChild("Head", true)
		local primary = instance.PrimaryPart
		if head and head:IsA("BasePart") then part = head
		elseif primary then part = primary end
	end
	if not part then
		warn("MYTHIC SUMMIT: tagged social object has no prompt part:", instance:GetFullName())
		return
	end

	local prompt = part:FindFirstChild("MythicSocialPrompt") :: ProximityPrompt?
	if not prompt then
		prompt = Instance.new("ProximityPrompt")
		prompt.Name = "MythicSocialPrompt"
		prompt.MaxActivationDistance = 10
		prompt.HoldDuration = 0
		prompt.RequiresLineOfSight = false
		prompt.Parent = part
	end

	local activity = if tag == "BaseCampNPC" then "NPC" else tostring(instance:GetAttribute("ActivityType") or "")
	if activity == "NPC" then
		prompt.ActionText = "Talk"
		prompt.ObjectText = tostring(instance:GetAttribute("NPCName") or "Base Camp Guide")
	elseif activity == "Campfire" then
		prompt.ActionText = "Gather"
		prompt.ObjectText = "Campfire"
	elseif activity == "Guitar" then
		prompt.ActionText = "Play Guitar"
		prompt.ObjectText = "Camp Guitar"
	elseif activity == "Seat" then
		prompt.ActionText = "Sit"
		prompt.ObjectText = "Rest Area"
	elseif activity == "PhotoSpot" then
		prompt.ActionText = "Take a Photo"
		prompt.ObjectText = "Scenic View"
	else
		warn("MYTHIC SUMMIT: unknown social activity type:", activity)
		return
	end

	local connection = prompt.Triggered:Connect(function(player)
		local root = rootOf(player)
		if not root or (root.Position - part.Position).Magnitude > 12 then return end

		if activity == "NPC" then
			local role = tostring(instance:GetAttribute("NPCRole") or "")
			local data = DIALOGUE[role]
			if data then
				dialogueRemote:FireClient(player, data)
			else
				noticeRemote:FireClient(player, "This guide has no information available.")
			end
		elseif activity == "Campfire" then
			noticeRemote:FireClient(player, "You joined the Base Camp gathering.")
		elseif activity == "Guitar" then
			local nearbyCount = 0
			for _, candidate in Players:GetPlayers() do
				local candidateRoot = rootOf(candidate)
				if candidateRoot and (candidateRoot.Position - part.Position).Magnitude <= 30 then nearbyCount += 1 end
			end
			local guitarDuration = math.clamp(20 + nearbyCount * 8, 20, 60)
			Workspace:SetAttribute("MythicCampGuitarUntil", os.time() + guitarDuration)
			if GUITAR_ANIMATION_ID <= 0 then
				noticeRemote:FireClient(player, "The guitar animation is waiting for its approved Studio asset.")
			else
				local character = player.Character
				local humanoid = character and character:FindFirstChildOfClass("Humanoid")
				if humanoid then
					local animator = humanoid:FindFirstChildOfClass("Animator") or Instance.new("Animator", humanoid)
					local animation = Instance.new("Animation")
					animation.AnimationId = "rbxassetid://" .. tostring(GUITAR_ANIMATION_ID)
					local ok, track = pcall(function() return animator:LoadAnimation(animation) end)
					animation:Destroy()
					if ok and track then track.Priority = Enum.AnimationPriority.Action; track:Play(0.2) end
				end
			end
		elseif activity == "Seat" then
			local seat = if instance:IsA("Seat") or instance:IsA("VehicleSeat") then instance else instance:FindFirstChildWhichIsA("Seat", true)
			local character = player.Character
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			if seat and seat:IsA("Seat") and humanoid then
				seat:Sit(humanoid)
			else
				noticeRemote:FireClient(player, "This rest spot is not configured with a Seat yet.")
			end
		elseif activity == "PhotoSpot" then
			noticeRemote:FireClient(player, "Open Photo Mode to capture this view.")
		end
	end)
	promptConnections[instance] = connection
end

local function detach(instance: Instance)
	local connection = promptConnections[instance]
	if connection then connection:Disconnect(); promptConnections[instance] = nil end
end

function Service.Init()
	for _, tag in {"BaseCampNPC", "SocialHubInteractable"} do
		for _, instance in CollectionService:GetTagged(tag) do attachPrompt(instance, tag) end
		CollectionService:GetInstanceAddedSignal(tag):Connect(function(instance) attachPrompt(instance, tag) end)
		CollectionService:GetInstanceRemovedSignal(tag):Connect(detach)
	end
end

return Service
