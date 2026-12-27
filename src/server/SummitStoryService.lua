--!strict
-- Place as ModuleScript: ServerScriptService/SummitStoryService
-- Duo stories require explicit consent from both players.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")

local SummitStoryService = {}
local remote: RemoteEvent
local pending: {[number]: {fromUserId: number, expiresAt: number}} = {}
local lastInvite: {[number]: number} = {}
local INVITE_COOLDOWN = 20
local INVITE_TTL = 25
local MAX_DUO_DISTANCE = 35

local function isAtSummit(player: Player): (boolean, BasePart?)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then return false, nil end
	for _, finish in CollectionService:GetTagged("SummitFinish") do
		if finish:IsA("BasePart") and (root.Position - finish.Position).Magnitude <= MAX_DUO_DISTANCE then
			return true, finish
		end
	end
	return false, nil
end

local function send(player: Player, action: string, data: any?)
	if player.Parent == Players then remote:FireClient(player, action, data) end
end

function SummitStoryService.Init()
	local existing = ReplicatedStorage:FindFirstChild("SummitStoryRemote")
	if existing and existing:IsA("RemoteEvent") then
		remote = existing
	else
		remote = Instance.new("RemoteEvent")
		remote.Name = "SummitStoryRemote"
		remote.Parent = ReplicatedStorage
	end

	remote.OnServerEvent:Connect(function(player, action, targetUserId)
		if action == "Invite" then
			if typeof(targetUserId) ~= "number" or targetUserId == player.UserId then return end
			local now = os.clock()
			if now - (lastInvite[player.UserId] or 0) < INVITE_COOLDOWN then return end
			local target = Players:GetPlayerByUserId(targetUserId)
			if not target then return end
			local fromAtSummit = isAtSummit(player)
			local targetAtSummit = isAtSummit(target)
			if not fromAtSummit or not targetAtSummit then
				send(player, "Notice", "Both players must be near the summit.")
				return
			end
			lastInvite[player.UserId] = now
			pending[target.UserId] = {fromUserId = player.UserId, expiresAt = now + INVITE_TTL}
			send(target, "InviteReceived", {fromUserId = player.UserId, fromName = player.DisplayName})
			send(player, "Notice", "Duo story invitation sent.")
		elseif action == "Respond" then
			if typeof(targetUserId) ~= "boolean" then return end
			local invite = pending[player.UserId]
			pending[player.UserId] = nil
			if not invite or invite.expiresAt < os.clock() then return end
			local inviter = Players:GetPlayerByUserId(invite.fromUserId)
			if not inviter or not targetUserId then
				if inviter then send(inviter, "Notice", "Duo invitation declined or expired.") end
				return
			end
			local a = isAtSummit(player)
			local b = isAtSummit(inviter)
			if not a or not b then
				send(player, "Notice", "Both players must remain near the summit.")
				send(inviter, "Notice", "Duo story could not start.")
				return
			end
			local storyId = tostring(os.time()) .. "-" .. tostring(math.min(player.UserId, inviter.UserId))
			send(player, "PlayStory", {mode = "Duo", partnerName = inviter.DisplayName, storyId = storyId})
			send(inviter, "PlayStory", {mode = "Duo", partnerName = player.DisplayName, storyId = storyId})
		end
	end)

	Players.PlayerRemoving:Connect(function(player)
		pending[player.UserId] = nil
		for userId, invite in pairs(pending) do
			if invite.fromUserId == player.UserId then pending[userId] = nil end
		end
	end)
end

function SummitStoryService.OnSummitReached(player: Player)
	send(player, "PlayStory", {mode = "Solo"})
end

return SummitStoryService
