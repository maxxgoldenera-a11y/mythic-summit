--!strict
-- Server-authoritative summit story selection and opt-in duo invitation.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")

local Service = {}
local remote: RemoteEvent
local pending: {[number]: {fromUserId: number, expiresAt: number}} = {}
local lastInvite: {[number]: number} = {}
local lastSummit: {[number]: number} = {}
local INVITE_COOLDOWN, INVITE_TTL, MAX_DISTANCE = 20, 30, 40

local function atSummit(player: Player): boolean
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then return false end
	for _, part in CollectionService:GetTagged("SummitFinish") do
		if part:IsA("BasePart") and (root.Position - part.Position).Magnitude <= MAX_DISTANCE then return true end
	end
	return false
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
		if action == "StartSolo" then
			if not atSummit(player) then return end
			send(player, "PlayStory", {mode = "Solo"})
		elseif action == "Invite" then
			if typeof(value) ~= "number" or value == player.UserId or not atSummit(player) then return end
			local now = os.clock()
			if now - (lastInvite[player.UserId] or 0) < INVITE_COOLDOWN then return end
			local target = Players:GetPlayerByUserId(value)
			if not target or not atSummit(target) then
				send(player, "Notice", "Ajak pemain yang juga berada di area summit.")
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
			if not atSummit(player) or not atSummit(inviter) then
				send(player, "Notice", "Kedua pemain harus tetap berada di summit.")
				send(inviter, "Notice", "Duo Story tidak dapat dimulai.")
				return
			end
			local id = tostring(os.time()) .. "-" .. tostring(math.min(player.UserId, inviter.UserId))
			send(player, "PlayStory", {mode="Duo", partnerName=inviter.DisplayName, storyId=id})
			send(inviter, "PlayStory", {mode="Duo", partnerName=player.DisplayName, storyId=id})
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		pending[player.UserId] = nil
		for userId, invite in pairs(pending) do
			if invite.fromUserId == player.UserId then pending[userId] = nil end
		end
	end)
end

function Service.OnSummitReached(player: Player)
	lastSummit[player.UserId] = os.clock()
	send(player, "ShowChoice", {solo=true, duo=true})
end

return Service
