--!strict
-- Server-authoritative summit story selection and opt-in duo invitation.
-- A recent server-awarded summit is required before any story can start.
local Players = game:GetService("Players")
local Session = require(script.Parent.ProfileSessionCoordinator)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")

local Service = {}
local remote: RemoteEvent
local pending: {[number]: {fromUserId: number, expiresAt: number}} = {}
local activeStory: {[number]: {id: string, startedAt: number, expiresAt: number, mode: string}} = {}
local MIN_STORY_COMPLETION_SECONDS = 8
local STORY_SESSION_TTL = 5 * 60
local lastInvite: {[number]: number} = {}
local lastRemoteRequest: {[number]: number} = {}
local lastSummit: {[number]: number} = {}
local INVITE_COOLDOWN, INVITE_TTL, MAX_DISTANCE = 20, 30, 40
local SUMMIT_STORY_WINDOW = 600

local function atSummit(player: Player): boolean
	if not Session.IsReady(player) then return false end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then return false end
	for _, part in CollectionService:GetTagged("SummitFinish") do
		if part:IsA("BasePart") and (root.Position - part.Position).Magnitude <= MAX_DISTANCE then return true end
	end
	return false
end

local function hasRecentSummit(player: Player): boolean
	local awardedAt = lastSummit[player.UserId]
	return awardedAt ~= nil and os.clock() - awardedAt <= SUMMIT_STORY_WINDOW
end

local function send(player: Player, action: string, payload: any?)
	if player.Parent == Players then remote:FireClient(player, action, payload) end
end

function Service.Init()
	local found = ReplicatedStorage:FindFirstChild("SummitStoryRemote")
	remote = if found and found:IsA("RemoteEvent") then found else Instance.new("RemoteEvent")
	remote.Name = "SummitStoryRemote"
	remote.Parent = ReplicatedStorage

	remote.OnServerEvent:Connect(function(player, action, value)
		if not Session.IsReady(player) or typeof(action) ~= "string" then return end
		local now = os.clock()
		if now - (lastRemoteRequest[player.UserId] or 0) < 0.25 then return end
		lastRemoteRequest[player.UserId] = now
		if action == "StoryComplete" then
			local active = activeStory[player.UserId]
			if not active or active.expiresAt < now then return end
			local storyId = active.id
			local function finishStory()
				local current = activeStory[player.UserId]
				if player.Parent ~= Players or not current or current.id ~= storyId then return end
				activeStory[player.UserId] = nil
				AchievementService.RecordStoryComplete(player, current.mode)
				player:SetAttribute("MythicAudioCue", if (tonumber(player:GetAttribute("CheckpointId")) or 0) >= 17 then "SummitApproach" else nil)
			end
			local remaining = MIN_STORY_COMPLETION_SECONDS - (now - active.startedAt)
			if remaining > 0 then task.delay(remaining, finishStory) else finishStory() end
		elseif action == "StartSolo" then
			if not atSummit(player) or not hasRecentSummit(player) then return end
			lastSummit[player.UserId] = nil
			local storyId = "solo-" .. tostring(player.UserId) .. "-" .. tostring(os.time())
			activeStory[player.UserId] = {id=storyId, startedAt=now, expiresAt=now + STORY_SESSION_TTL, mode="Solo"}
			player:SetAttribute("MythicAudioCue", "LonelySoul")
			send(player, "PlayStory", {mode = "Solo", storyId=storyId})
		elseif action == "Invite" then
			if typeof(value) ~= "number" or value ~= value or value == math.huge or value == -math.huge
				or value < 1 or value > 9e15 or value ~= math.floor(value)
				or value == player.UserId or not atSummit(player) or not hasRecentSummit(player) then return end
			if now - (lastInvite[player.UserId] or 0) < INVITE_COOLDOWN then return end
			local target = Players:GetPlayerByUserId(value)
			if not target or not atSummit(target) or not hasRecentSummit(target) then
				send(player, "Notice", "Pilih pemain yang juga baru menyelesaikan pendakian dan berada di area summit.")
				return
			end
			lastInvite[player.UserId] = now
			pending[target.UserId] = {fromUserId = player.UserId, expiresAt = now + INVITE_TTL}
			send(target, "InviteReceived", {fromUserId = player.UserId, fromName = player.DisplayName})
			send(player, "Notice", "Undangan Duo Story dikirim.")
		elseif action == "Respond" then
			if typeof(value) ~= "boolean" then return end
			local invite = pending[player.UserId]
			pending[player.UserId] = nil
			if not invite or invite.expiresAt < os.clock() then return end
			local inviter = Players:GetPlayerByUserId(invite.fromUserId)
			if not inviter or not value then
				if inviter then send(inviter, "Notice", "Undangan Duo ditolak atau kedaluwarsa.") end
				return
			end
			if not atSummit(player) or not atSummit(inviter) or not hasRecentSummit(player) or not hasRecentSummit(inviter) then
				send(player, "Notice", "Kedua pemain harus baru menyelesaikan pendakian dan tetap berada di summit.")
				send(inviter, "Notice", "Duo Story tidak dapat dimulai.")
				return
			end
			lastSummit[player.UserId] = nil
			lastSummit[inviter.UserId] = nil
			local id = tostring(os.time()) .. "-" .. tostring(math.min(player.UserId, inviter.UserId))
			activeStory[player.UserId] = {id=id, startedAt=now, expiresAt=now + STORY_SESSION_TTL, mode="Duo"}
			activeStory[inviter.UserId] = {id=id, startedAt=now, expiresAt=now + STORY_SESSION_TTL}
			player:SetAttribute("MythicAudioCue", "LonelySoul")
			send(player, "PlayStory", {mode="Duo", partnerName=inviter.DisplayName, storyId=id})
			inviter:SetAttribute("MythicAudioCue", "LonelySoul")
			send(inviter, "PlayStory", {mode="Duo", partnerName=player.DisplayName, storyId=id})
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		pending[player.UserId] = nil
		lastSummit[player.UserId] = nil
		lastInvite[player.UserId] = nil
		lastRemoteRequest[player.UserId] = nil
		activeStory[player.UserId] = nil
		for userId, invite in pairs(pending) do
			if invite.fromUserId == player.UserId then pending[userId] = nil end
		end
	end)
end

function Service.OnSummitReached(player: Player)
	if not Session.IsReady(player) then return end
	lastSummit[player.UserId] = os.clock()
	send(player, "ShowChoice", {solo=true, duo=true})
end

return Service
