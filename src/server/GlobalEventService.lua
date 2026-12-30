--!strict
-- Cross-server announcements, scheduled announcements, and live event state.
-- Only the experience creator (user-owned experiences) or explicit AdminUserIds
-- may publish. MessagingService delivery is best-effort; durable state is stored
-- in DataStore and re-read by each server.

local Players = game:GetService("Players")
local MessagingService = game:GetService("MessagingService")
local DataStoreService = require(script.Parent.LocalTestDataStores)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local TextService = game:GetService("TextService")
local Config = require(script.Parent.Config)

local Service = {}
local store = DataStoreService:GetDataStore("MythicSummit_GlobalEvents_v1")
local ANNOUNCE_TOPIC = "MythicSummit_Announcements_v1"
local EVENT_TOPIC = "MythicSummit_LiveEvents_v1"
local POLL_SECONDS = 30
local CLAIM_SECONDS = 90
local MAX_SCHEDULES = 50
local adminCooldown: {[number]: number} = {}
local seenMessages: {[string]: number} = {}

local remotes = ReplicatedStorage:FindFirstChild("MythicEventRemotes") :: Folder?
if not remotes then
	remotes = Instance.new("Folder")
	remotes.Name = "MythicEventRemotes"
	remotes.Parent = ReplicatedStorage
end
local clientEvent = remotes:FindFirstChild("ClientEvent") :: RemoteEvent?
if not clientEvent then
	clientEvent = Instance.new("RemoteEvent")
	clientEvent.Name = "ClientEvent"
	clientEvent.Parent = remotes
end
local adminAction = remotes:FindFirstChild("AdminAction") :: RemoteFunction?
if not adminAction then
	adminAction = Instance.new("RemoteFunction")
	adminAction.Name = "AdminAction"
	adminAction.Parent = remotes
end
local adminStatus = remotes:FindFirstChild("AdminStatus") :: RemoteFunction?
if not adminStatus then
	adminStatus = Instance.new("RemoteFunction")
	adminStatus.Name = "AdminStatus"
	adminStatus.Parent = remotes
end

local function isAdmin(player: Player): boolean
	if game.CreatorType == Enum.CreatorType.User and player.UserId == game.CreatorId then return true end
	for _, userId in Config.AdminUserIds or {} do
		if userId == player.UserId then return true end
	end
	return false
end

local function cleanText(value: any, maxLength: number): string?
	if typeof(value) ~= "string" then return nil end
	local cleaned = string.gsub(value, "[%c]", " ")
	cleaned = string.sub(cleaned, 1, maxLength)
	if string.match(cleaned, "%S") == nil then return nil end
	return cleaned
end

local function filterBroadcastText(player: Player, value: any, maxLength: number): string?
	local cleaned = cleanText(value, maxLength)
	if not cleaned then return nil end
	local ok, filtered = pcall(function()
		local result = TextService:FilterStringAsync(cleaned, player.UserId)
		return result:GetNonChatStringForBroadcastAsync()
	end)
	if not ok or typeof(filtered) ~= "string" or string.match(filtered, "%S") == nil then return nil end
	return filtered
end

local function validTarget(target: any, jobId: any): boolean
	if target == "all" or target == "public" then return true end
	return target == "server" and typeof(jobId) == "string" and #jobId > 0 and #jobId <= 128
end

local function shouldDisplay(target: string, jobId: string?): boolean
	if target == "public" and game.PrivateServerId ~= "" then return false end
	if target == "server" and jobId ~= game.JobId then return false end
	return true
end

local function deliverAnnouncement(message: any)
	if typeof(message) ~= "table" or typeof(message.Id) ~= "string" then return end
	local now = os.time()
	if seenMessages[message.Id] and now - seenMessages[message.Id] < 3600 then return end
	seenMessages[message.Id] = now
	if not shouldDisplay(tostring(message.Target), message.JobId) then return end
	local title = cleanText(message.Title, 80)
	local body = cleanText(message.Body, 240)
	if not title or not body then return end
	clientEvent:FireAllClients("Announcement", {Id=message.Id, Title=title, Body=body})
end

local function deliverEvent(message: any)
	if typeof(message) ~= "table" or typeof(message.Id) ~= "string" then return end
	local now = os.time()
	if seenMessages[message.Id] and now - seenMessages[message.Id] < 3600 then return end
	seenMessages[message.Id] = now
	if not shouldDisplay(tostring(message.Target or "all"), message.JobId) then return end
	clientEvent:FireAllClients("LiveEvent", message)
end

local function publish(topic: string, payload: {[string]: any})
	local ok, err = pcall(function() MessagingService:PublishAsync(topic, payload) end)
	if not ok then warn("MYTHIC SUMMIT: cross-server publish failed:", err) end
	return ok
end

local function publishAnnouncement(title: string, body: string, target: string, jobId: string?)
	local message = {Id=HttpService:GenerateGUID(false), Title=title, Body=body, Target=target, JobId=jobId, CreatedAt=os.time()}
	deliverAnnouncement(message)
	return publish(ANNOUNCE_TOPIC, message)
end

local function updateSchedule(schedule: {[string]: any})
	local ok, result = pcall(function()
		return store:UpdateAsync("Schedules", function(raw)
			local list = if typeof(raw) == "table" then raw else {}
			local now = os.time()
			for index = #list, 1, -1 do
				local item = list[index]
				if typeof(item) == "table" and item.Status == "Delivered"
					and typeof(item.DeliveredAt) == "number" and now - item.DeliveredAt > 30 * 24 * 60 * 60 then
					table.remove(list, index)
				end
			end
			local count = 0
			for _, item in list do if typeof(item) == "table" and item.Status ~= "Delivered" then count += 1 end end
			if count >= MAX_SCHEDULES then return nil end
			table.insert(list, schedule)
			return list
		end)
	end)
	return ok and typeof(result) == "table"
end

local function claimSchedule(scheduleId: string): any?
	local ok, result = pcall(function()
		return store:UpdateAsync("Schedules", function(raw)
			if typeof(raw) ~= "table" then return raw end
			for _, item in raw do
				if typeof(item) == "table" and item.Id == scheduleId then
					local now = os.time()
					if item.Status == "Delivered" then return raw end
					if item.ClaimedUntil and item.ClaimedUntil > now and item.ClaimedBy ~= game.JobId then return raw end
					item.ClaimedBy = game.JobId
					item.ClaimedUntil = now + CLAIM_SECONDS
					return raw
				end
			end
			return raw
		end)
	end)
	if not ok or typeof(result) ~= "table" then return nil end
	for _, item in result do
		if typeof(item) == "table" and item.Id == scheduleId and item.ClaimedBy == game.JobId then return item end
	end
	return nil
end

local function markScheduleDelivered(scheduleId: string)
	pcall(function()
		store:UpdateAsync("Schedules", function(raw)
			if typeof(raw) ~= "table" then return raw end
			for _, item in raw do
				if typeof(item) == "table" and item.Id == scheduleId and item.ClaimedBy == game.JobId then
					item.Status = "Delivered"
					item.DeliveredAt = os.time()
					item.ClaimedUntil = nil
				end
			end
			return raw
		end)
	end)
end

local function checkScheduledAnnouncements()
	local ok, list = pcall(function() return store:GetAsync("Schedules") end)
	if not ok or typeof(list) ~= "table" then return end
	local now = os.time()
	for _, schedule in list do
		-- A server-targeted schedule must only be claimed by its intended JobId.
		-- Otherwise an unrelated server could acquire the global claim, publish a
		-- message that every server correctly filters out, and mark it delivered.
		local targetMatches = typeof(schedule) == "table"
			and (schedule.Target ~= "server" or schedule.JobId == game.JobId)
		if typeof(schedule) == "table" and targetMatches and schedule.Status ~= "Delivered"
			and typeof(schedule.At) == "number" and schedule.At <= now then
			local claimed = claimSchedule(tostring(schedule.Id))
			if claimed then
				local message = {
					Id=claimed.Id,
					Title=claimed.Title,
					Body=claimed.Body,
					Target=claimed.Target or "all",
					JobId=claimed.JobId,
					CreatedAt=now,
				}
				deliverAnnouncement(message)
				if publish(ANNOUNCE_TOPIC, message) then markScheduleDelivered(tostring(schedule.Id)) end
			end
		end
	end
end

local function setLiveEvent(event: {[string]: any})
	local ok, result = pcall(function()
		return store:UpdateAsync("CurrentEvent", function()
			return event
		end)
	end)
	if not ok then return false end
	local payload = if typeof(result) == "table" then result else event
	payload.Target = payload.Target or "all"
	deliverEvent(payload)
	publish(EVENT_TOPIC, payload)
	return true
end

local function checkEventMilestones()
	local ok, event = pcall(function() return store:GetAsync("CurrentEvent") end)
	if not ok or typeof(event) ~= "table" then return end
	deliverEvent(event)
	if event.Ended == true then return end
	local now = os.time()
	local milestones = {
		{Key="StartingSoon", At=event.StartAt and event.StartAt - 300, Text="Event Starting Soon"},
		{Key="Started", At=event.StartAt, Text="Event Started"},
		{Key="EndingSoon", At=event.EndAt and event.EndAt - 300, Text="Event Ending Soon"},
		{Key="Ended", At=event.EndAt, Text="Event Ended"},
	}
	for _, milestone in milestones do
		if typeof(milestone.At) == "number" and now >= milestone.At
			and not (event.SentMilestones and event.SentMilestones[milestone.Key]) then
			local claimedHere = false
			local updatedOk, updated = pcall(function()
				return store:UpdateAsync("CurrentEvent", function(raw)
					claimedHere = false
					if typeof(raw) ~= "table" then return raw end
					raw.SentMilestones = if typeof(raw.SentMilestones) == "table" then raw.SentMilestones else {}
					if not raw.SentMilestones[milestone.Key] then
						raw.SentMilestones[milestone.Key] = true
						raw.LastMilestoneId = HttpService:GenerateGUID(false)
						claimedHere = true
					end
					return raw
				end)
			end)
			-- UpdateAsync returns the current record even when another server already
			-- claimed this milestone. Only the server whose callback made the claim
			-- may publish, otherwise every polling server can rebroadcast it.
			if updatedOk and claimedHere and typeof(updated) == "table" and updated.LastMilestoneId then
				local message = {
					Id=updated.LastMilestoneId,
					Title=milestone.Text,
					Body=tostring(updated.Name or "MYTHIC SUMMIT event"),
					Target=updated.Target or "all",
					JobId=updated.JobId,
				}
				deliverAnnouncement(message)
				publish(ANNOUNCE_TOPIC, message)
			end
			if milestone.Key == "Ended" and updatedOk then
				setLiveEvent({Id=HttpService:GenerateGUID(false), Name="Event Ended", Theme="", Target="all", Ended=true, EndAt=os.time()})
				return
			end
		end
	end
end

local function handleAdminAction(player: Player, action: any, payload: any)
	if not isAdmin(player) then return false, "Not authorized." end
	local now = os.clock()
	if now - (adminCooldown[player.UserId] or 0) < 3 then return false, "Please wait before sending another action." end
	adminCooldown[player.UserId] = now
	if typeof(action) ~= "string" or typeof(payload) ~= "table" then return false, "Invalid request." end

	if action == "Announce" or action == "Schedule" then
		local title = filterBroadcastText(player, payload.Title, 80)
		local body = filterBroadcastText(player, payload.Body, 240)
		local target = payload.Target
		local jobId = payload.JobId
		if not title or not body or not validTarget(target, jobId) then return false, "Invalid announcement fields." end
		if action == "Announce" then
			local ok = publishAnnouncement(title, body, target, jobId)
			return ok, if ok then "Announcement sent." else "MessagingService unavailable; retry later."
		end
		local at = tonumber(payload.At)
		if not at or at < os.time() + 60 or at > os.time() + 90 * 24 * 60 * 60 then
			return false, "Schedule must be at least one minute and no more than 90 days ahead."
		end
		local schedule = {Id=HttpService:GenerateGUID(false), Title=title, Body=body, Target=target, JobId=jobId, At=math.floor(at), Status="Pending"}
		local ok = updateSchedule(schedule)
		return ok, if ok then "Announcement scheduled." else "Schedule storage failed or the schedule list is full."
	elseif action == "StartEvent" then
		local name = filterBroadcastText(player, payload.Name, 80)
		local theme = filterBroadcastText(player, payload.Theme, 40)
		local target = payload.Target or "all"
		local startAt = tonumber(payload.StartAt) or os.time()
		local endAt = tonumber(payload.EndAt)
		if not name or not theme or (target ~= "all" and target ~= "public") or not endAt or endAt <= startAt or endAt > startAt + 30 * 24 * 60 * 60 then
			return false, "Invalid live event configuration."
		end
		local event = {Id=HttpService:GenerateGUID(false), Name=name, Theme=theme, Target=target, StartAt=math.floor(startAt), EndAt=math.floor(endAt), SentMilestones={}}
		local ok = setLiveEvent(event)
		return ok, if ok then "Live event state published." else "Event storage failed."
	elseif action == "EndEvent" then
		local ok = setLiveEvent({Id=HttpService:GenerateGUID(false), Name="Event Ended", Theme="", Target="all", Ended=true, EndAt=os.time()})
		return ok, if ok then "Live event ended." else "Event storage failed."
	end
	return false, "Unknown action."
end

adminAction.OnServerInvoke = handleAdminAction
adminStatus.OnServerInvoke = function(player: Player) return isAdmin(player) end

function Service.Init()
	pcall(function()
		MessagingService:SubscribeAsync(ANNOUNCE_TOPIC, function(message)
			deliverAnnouncement(message.Data)
		end)
	end)
	pcall(function()
		MessagingService:SubscribeAsync(EVENT_TOPIC, function(message)
			deliverEvent(message.Data)
		end)
	end)
	local ok, event = pcall(function() return store:GetAsync("CurrentEvent") end)
	if ok and typeof(event) == "table" and event.Ended ~= true then deliverEvent(event) end

	task.spawn(function()
		while true do
			checkScheduledAnnouncements()
			checkEventMilestones()
			task.wait(POLL_SECONDS)
		end
	end)
end

Players.PlayerRemoving:Connect(function(player)
	adminCooldown[player.UserId] = nil
end)

return Service
