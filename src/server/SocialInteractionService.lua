--!strict
-- Server-authoritative social emotes, six-player group emotes, and consent-based
-- nearby player interactions. Animation asset IDs intentionally remain zero
-- until original MYTHIC SUMMIT animations are uploaded and approved in Studio.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Service = {}
local MAX_GROUP_SIZE = 6
local INTERACTION_DISTANCE = 12
local GROUP_INVITE_DISTANCE = 24
local REQUEST_COOLDOWN = 1.0
local INVITE_TTL = 20

local EMOTES = {
	{Id="wave", Name="Wave", Category="Greeting & Social", AnimationId=0},
	{Id="greeting", Name="Friendly Greeting", Category="Greeting & Social", AnimationId=0},
	{Id="bow", Name="Bow", Category="Greeting & Social", AnimationId=0},
	{Id="salute", Name="Salute", Category="Greeting & Social", AnimationId=0},
	{Id="cheer", Name="Cheer", Category="Celebration", AnimationId=0},
	{Id="victory", Name="Victory", Category="Celebration", AnimationId=0},
	{Id="clap", Name="Clap", Category="Celebration", AnimationId=0},
	{Id="joy", Name="Jump for Joy", Category="Celebration", AnimationId=0},
	{Id="point", Name="Point Ahead", Category="Adventure", AnimationId=0},
	{Id="lookout", Name="Lookout", Category="Adventure", AnimationId=0},
	{Id="stretch", Name="Stretch", Category="Adventure", AnimationId=0},
	{Id="ready", Name="Ready Stance", Category="Adventure", AnimationId=0},
	{Id="relax", Name="Sit & Relax", Category="Relaxation", AnimationId=0},
	{Id="crossleg", Name="Cross-Legged Sit", Category="Relaxation", AnimationId=0},
	{Id="rest", Name="Rest", Category="Relaxation", AnimationId=0},
	{Id="meditate", Name="Meditate", Category="Relaxation", AnimationId=0},
	{Id="team_pose", Name="Team Pose", Category="Group Interaction", AnimationId=0},
	{Id="group_cheer", Name="Group Cheer", Category="Group Interaction", AnimationId=0},
	{Id="summit_pose", Name="Summit Pose", Category="Group Interaction", AnimationId=0},
	{Id="together", Name="Shoulder-to-Shoulder", Category="Group Interaction", AnimationId=0},
}

local INTERACTIONS = {
	high_five = {Name="High Five", A=0, B=0},
	handshake = {Name="Handshake", A=0, B=0},
	wave = {Name="Wave", A=0, B=0},
	fist_bump = {Name="Fist Bump", A=0, B=0},
	friendly_greeting = {Name="Friendly Greeting", A=0, B=0},
}

local emoteById = {}
for _, emote in EMOTES do emoteById[emote.Id] = emote end

local remotes = ReplicatedStorage:FindFirstChild("MythicSocialRemotes") :: Folder?
if not remotes then
	remotes = Instance.new("Folder")
	remotes.Name = "MythicSocialRemotes"
	remotes.Parent = ReplicatedStorage
end

local actionRemote = remotes:FindFirstChild("Action") :: RemoteEvent?
if not actionRemote then
	actionRemote = Instance.new("RemoteEvent")
	actionRemote.Name = "Action"
	actionRemote.Parent = remotes
end
local noticeRemote = remotes:FindFirstChild("Notice") :: RemoteEvent?
if not noticeRemote then
	noticeRemote = Instance.new("RemoteEvent")
	noticeRemote.Name = "Notice"
	noticeRemote.Parent = remotes
end
local catalogRemote = remotes:FindFirstChild("Catalog") :: RemoteFunction?
if not catalogRemote then
	catalogRemote = Instance.new("RemoteFunction")
	catalogRemote.Name = "Catalog"
	catalogRemote.Parent = remotes
end
local promptRemote = remotes:FindFirstChild("Prompt") :: RemoteEvent?
if not promptRemote then
	promptRemote = Instance.new("RemoteEvent")
	promptRemote.Name = "Prompt"
	promptRemote.Parent = remotes
end

local lastRequest: {[number]: number} = {}
local activeTracks: {[number]: AnimationTrack} = {}
local groupByHost: {[number]: {[number]: Player}} = {}
local hostByMember: {[number]: number} = {}
local pendingGroup: {[number]: {Host: Player, Group: {[number]: Player}, ExpiresAt: number}} = {}
local pendingInteraction: {[number]: {From: Player, Kind: string, ExpiresAt: number}} = {}
local busyInteraction: {[number]: number} = {}

local function notice(player: Player, message: string)
	if player.Parent == Players then noticeRemote:FireClient(player, message) end
end

local function isValidUserId(value: any): boolean
	return typeof(value) == "number" and value == value and value > 0
		and value < math.huge and value % 1 == 0 and value <= 2_147_483_647
end

local function canRequest(player: Player): boolean
	local now = os.clock()
	local previous = lastRequest[player.UserId] or 0
	if now - previous < REQUEST_COOLDOWN then return false end
	lastRequest[player.UserId] = now
	return true
end

local function getRoot(player: Player): BasePart?
	local character = player.Character
	if not character then return nil end
	local root = character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end

local function areNearby(a: Player, b: Player, distance: number): boolean
	local rootA, rootB = getRoot(a), getRoot(b)
	return rootA ~= nil and rootB ~= nil and (rootA.Position - rootB.Position).Magnitude <= distance
end

local function getAnimator(player: Player): Animator?
	local character = player.Character
	if not character then return nil end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid then return nil end
	local animator = humanoid:FindFirstChildOfClass("Animator")
	if not animator then
		animator = Instance.new("Animator")
		animator.Parent = humanoid
	end
	return animator
end

local function playAnimation(player: Player, animationId: number): boolean
	if animationId <= 0 then
		notice(player, "Emote animation is waiting for its approved Studio asset.")
		return false
	end
	local animator = getAnimator(player)
	if not animator then return false end
	local animation = Instance.new("Animation")
	animation.AnimationId = "rbxassetid://" .. tostring(animationId)
	local ok, track = pcall(function()
		return animator:LoadAnimation(animation)
	end)
	animation:Destroy()
	if not ok or not track then
		notice(player, "This animation could not be loaded.")
		return false
	end
	local previous = activeTracks[player.UserId]
	if previous then pcall(function() previous:Stop(0.15); previous:Destroy() end) end
	activeTracks[player.UserId] = track
	track.Priority = Enum.AnimationPriority.Action
	track.Looped = false
	track:Play(0.15)
	track.Stopped:Once(function()
		if activeTracks[player.UserId] == track then activeTracks[player.UserId] = nil end
		track:Destroy()
	end)
	return true
end

local function clearGroup(hostUserId: number)
	local members = groupByHost[hostUserId]
	if members then
		for userId in members do
			if hostByMember[userId] == hostUserId then hostByMember[userId] = nil end
		end
	end
	groupByHost[hostUserId] = nil
end

local function createGroup(host: Player)
	if hostByMember[host.UserId] then
		notice(host, "Leave your current Group Emote before creating another.")
		return
	end
	groupByHost[host.UserId] = {[host.UserId] = host}
	hostByMember[host.UserId] = host.UserId
	notice(host, "Group Emote created. Invite nearby players to join.")
end

local function inviteGroup(host: Player, targetUserId: number)
	local members = groupByHost[host.UserId]
	local target = Players:GetPlayerByUserId(targetUserId)
	if not members or hostByMember[host.UserId] ~= host.UserId then
		notice(host, "Create a Group Emote first.")
		return
	end
	if not target or target == host or not areNearby(host, target, GROUP_INVITE_DISTANCE) then
		notice(host, "That player is not nearby.")
		return
	end
	if hostByMember[target.UserId] then
		notice(host, "That player is already in a Group Emote.")
		return
	end
	local existingInvite = pendingGroup[target.UserId]
	if existingInvite and existingInvite.ExpiresAt >= os.clock() and existingInvite.Host.Parent == Players then
		notice(host, "That player already has a pending Group Emote invitation.")
		return
	end
	pendingGroup[target.UserId] = nil
	local count = 0
	for _ in members do count += 1 end
	if count >= MAX_GROUP_SIZE then
		notice(host, "Group Emote is full (6 players maximum).")
		return
	end
	pendingGroup[target.UserId] = {Host=host, Group=members, ExpiresAt=os.clock() + INVITE_TTL}
	promptRemote:FireClient(target, "Group", {HostUserId=host.UserId, HostName=host.DisplayName})
	notice(host, "Group Emote invitation sent.")
end

local function respondGroup(target: Player, accepted: boolean)
	local invite = pendingGroup[target.UserId]
	pendingGroup[target.UserId] = nil
	if not invite or invite.ExpiresAt < os.clock() or invite.Host.Parent ~= Players
		or groupByHost[invite.Host.UserId] ~= invite.Group then
		notice(target, "That Group Emote invitation expired.")
		return
	end
	if not accepted then notice(invite.Host, target.DisplayName .. " declined the invitation."); return end
	if hostByMember[target.UserId] then
		notice(target, "Leave your current Group Emote before accepting another invitation.")
		return
	end
	if not areNearby(invite.Host, target, GROUP_INVITE_DISTANCE) then
		notice(target, "Move closer to join that Group Emote.")
		return
	end
	local members = groupByHost[invite.Host.UserId]
	if not members then notice(target, "That Group Emote is no longer active."); return end
	local count = 0
	for _ in members do count += 1 end
	if count >= MAX_GROUP_SIZE then notice(target, "Group Emote is full."); return end
	members[target.UserId] = target
	hostByMember[target.UserId] = invite.Host.UserId
	notice(target, "You joined " .. invite.Host.DisplayName .. "'s Group Emote.")
	notice(invite.Host, target.DisplayName .. " joined your Group Emote.")
end

local function startGroupEmote(host: Player, emoteId: string)
	local members = groupByHost[host.UserId]
	local emote = emoteById[emoteId]
	if not members or hostByMember[host.UserId] ~= host.UserId then
		notice(host, "Create a Group Emote first.")
		return
	end
	if not emote then return end
	local valid = {}
	for userId, member in members do
		if member.Parent == Players and areNearby(host, member, GROUP_INVITE_DISTANCE) then
			table.insert(valid, member)
		else
			members[userId] = nil
			hostByMember[userId] = nil
		end
	end
	if #valid == 0 or #valid > MAX_GROUP_SIZE then return end
	if emote.AnimationId <= 0 then
		notice(host, "Group Emote animation is waiting for its approved Studio asset.")
		return
	end
	for _, member in valid do
		task.delay(0.2, function()
			if member.Parent == Players then playAnimation(member, emote.AnimationId) end
		end)
	end
end

local function requestInteraction(from: Player, targetUserId: number, kind: string)
	local target = Players:GetPlayerByUserId(targetUserId)
	local interaction = INTERACTIONS[kind]
	if not target or target == from or not interaction then return end
	if not areNearby(from, target, INTERACTION_DISTANCE) then
		notice(from, "Move closer before requesting an interaction.")
		return
	end
	if busyInteraction[from.UserId] or busyInteraction[target.UserId] then
		notice(from, "One of the players is already interacting.")
		return
	end
	local existingRequest = pendingInteraction[target.UserId]
	if existingRequest and existingRequest.ExpiresAt >= os.clock() and existingRequest.From.Parent == Players then
		notice(from, "That player already has a pending interaction request.")
		return
	end
	pendingInteraction[target.UserId] = nil
	pendingInteraction[target.UserId] = {From=from, Kind=kind, ExpiresAt=os.clock() + INVITE_TTL}
	promptRemote:FireClient(target, "Interaction", {FromUserId=from.UserId, FromName=from.DisplayName, Kind=kind, Name=interaction.Name})
	notice(from, "Interaction request sent. Waiting for approval.")
end

local function respondInteraction(target: Player, accepted: boolean)
	local pending = pendingInteraction[target.UserId]
	pendingInteraction[target.UserId] = nil
	if not pending or pending.ExpiresAt < os.clock() or pending.From.Parent ~= Players then
		notice(target, "That interaction request expired.")
		return
	end
	local from = pending.From
	if not accepted then notice(from, target.DisplayName .. " declined the interaction."); return end
	if not areNearby(from, target, INTERACTION_DISTANCE) then
		notice(target, "Move closer before accepting.")
		notice(from, "Interaction cancelled because the players moved apart.")
		return
	end
	if busyInteraction[from.UserId] or busyInteraction[target.UserId] then return end
	local interaction = INTERACTIONS[pending.Kind]
	if not interaction then return end
	if interaction.A <= 0 or interaction.B <= 0 then
		notice(from, "Interaction animation is waiting for its approved Studio assets.")
		notice(target, "Interaction animation is waiting for its approved Studio assets.")
		return
	end
	local token = os.clock()
	busyInteraction[from.UserId] = token
	busyInteraction[target.UserId] = token
	playAnimation(from, interaction.A)
	playAnimation(target, interaction.B)
	task.delay(5, function()
		if busyInteraction[from.UserId] == token then busyInteraction[from.UserId] = nil end
		if busyInteraction[target.UserId] == token then busyInteraction[target.UserId] = nil end
	end)
end

catalogRemote.OnServerInvoke = function(_player: Player)
	local catalog = {}
	for _, emote in EMOTES do
		table.insert(catalog, {Id=emote.Id, Name=emote.Name, Category=emote.Category, Available=emote.AnimationId > 0})
	end
	local interactionCatalog = {}
	for id, item in INTERACTIONS do
		table.insert(interactionCatalog, {Id=id, Name=item.Name, Available=item.A > 0 and item.B > 0})
	end
	return {Emotes=catalog, Interactions=interactionCatalog, MaxGroupSize=MAX_GROUP_SIZE}
end

function Service.Init()
	actionRemote.OnServerEvent:Connect(function(player: Player, action: any, first: any, second: any)
		if typeof(action) ~= "string" or not canRequest(player) then return end
		if action == "PlayEmote" and typeof(first) == "string" then
			local emote = emoteById[first]
			if emote then playAnimation(player, emote.AnimationId) end
		elseif action == "CreateGroup" then
			createGroup(player)
		elseif action == "InviteGroup" and isValidUserId(first) then
			inviteGroup(player, first)
		elseif action == "RespondGroup" and typeof(first) == "boolean" then
			respondGroup(player, first)
		elseif action == "PlayGroupEmote" and typeof(first) == "string" then
			startGroupEmote(player, first)
		elseif action == "LeaveGroup" then
			local hostId = hostByMember[player.UserId]
			if hostId then
				if hostId == player.UserId then clearGroup(hostId)
				else
					local members = groupByHost[hostId]
					if members then members[player.UserId] = nil end
					hostByMember[player.UserId] = nil
				end
			end
		elseif action == "RequestInteraction" and isValidUserId(first) and typeof(second) == "string" then
			requestInteraction(player, first, second)
		elseif action == "RespondInteraction" and typeof(first) == "boolean" then
			respondInteraction(player, first)
		end
	end)

	Players.PlayerRemoving:Connect(function(player)
		lastRequest[player.UserId] = nil
		pendingGroup[player.UserId] = nil
		pendingInteraction[player.UserId] = nil
		busyInteraction[player.UserId] = nil
		local hostId = hostByMember[player.UserId]
		if hostId then
			if hostId == player.UserId then clearGroup(hostId)
			else
				local members = groupByHost[hostId]
				if members then members[player.UserId] = nil end
				hostByMember[player.UserId] = nil
			end
		end
		local track = activeTracks[player.UserId]
		if track then pcall(function() track:Stop(); track:Destroy() end) end
		activeTracks[player.UserId] = nil
	end)
end

return Service
