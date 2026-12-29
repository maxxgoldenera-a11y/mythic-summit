--!strict
-- In-experience public server directory backed by MemoryStore. Private servers
-- are deliberately never published or listed; Roblox's native private-server
-- invite and privacy controls remain authoritative.

local Players = game:GetService("Players")
local MemoryStoreService = game:GetService("MemoryStoreService")
local TeleportService = game:GetService("TeleportService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Service = {}
local MAX_PLAYERS = 20
local HEARTBEAT_SECONDS = 30
local ENTRY_TTL_SECONDS = 90
local MAX_RESULTS = 30
local mapOk, mapResult = pcall(function() return MemoryStoreService:GetSortedMap("MythicSummit_PublicServers_v1") end)
local serverMap = if mapOk then mapResult else nil
if not mapOk then warn("MYTHIC SUMMIT: MemoryStore server browser unavailable:", mapResult) end

local remotes = ReplicatedStorage:FindFirstChild("MythicServerBrowserRemotes") :: Folder?
if not remotes then
	remotes = Instance.new("Folder")
	remotes.Name = "MythicServerBrowserRemotes"
	remotes.Parent = ReplicatedStorage
end
local getServers = remotes:FindFirstChild("GetServers") :: RemoteFunction?
if not getServers then
	getServers = Instance.new("RemoteFunction")
	getServers.Name = "GetServers"
	getServers.Parent = remotes
end
local joinServer = remotes:FindFirstChild("JoinServer") :: RemoteFunction?
if not joinServer then
	joinServer = Instance.new("RemoteFunction")
	joinServer.Name = "JoinServer"
	joinServer.Parent = remotes
end

local function isPublicServer(): boolean
	return game.JobId ~= "" and game.PrivateServerId == ""
end

local lastRequest: {[number]: number} = {}
local lastJoin: {[number]: number} = {}
local publishQueued = false

local function publishPresence()
	if not serverMap or not isPublicServer() then return end
	local value = {
		PlaceId=game.PlaceId,
		JobId=game.JobId,
		PlayerCount=#Players:GetPlayers(),
		MaxPlayers=MAX_PLAYERS,
		UpdatedAt=os.time(),
	}
	local ok, err = pcall(function()
		serverMap:SetAsync(game.JobId, value, ENTRY_TTL_SECONDS, value.PlayerCount)
	end)
	if not ok then warn("MYTHIC SUMMIT: server directory heartbeat failed:", err) end
end

local function schedulePresence()
	if publishQueued then return end
	publishQueued = true
	task.delay(2, function()
		publishQueued = false
		publishPresence()
	end)
end

local function readServers()
	if not serverMap then return {} end
	local ok, entries = pcall(function()
		return serverMap:GetRangeAsync(Enum.SortDirection.Ascending, MAX_RESULTS)
	end)
	if not ok or typeof(entries) ~= "table" then return {} end
	local results = {}
	for _, entry in entries do
		local value = entry.value
		if typeof(value) == "table" and value.PlaceId == game.PlaceId
			and typeof(value.JobId) == "string" and value.JobId ~= game.JobId
			and typeof(value.PlayerCount) == "number" and value.PlayerCount < MAX_PLAYERS
			and os.time() - (tonumber(value.UpdatedAt) or 0) <= ENTRY_TTL_SECONDS then
			table.insert(results, {
				JobId=value.JobId,
				PlayerCount=math.clamp(math.floor(value.PlayerCount), 0, MAX_PLAYERS),
				MaxPlayers=MAX_PLAYERS,
			})
		end
	end
	return results
end

getServers.OnServerInvoke = function(player: Player)
	local now = os.clock()
	if now - (lastRequest[player.UserId] or 0) < 3 then return {} end
	lastRequest[player.UserId] = now
	return readServers()
end

joinServer.OnServerInvoke = function(player: Player, jobId: any)
	if not serverMap then return false, "Server directory is unavailable." end
	local now = os.clock()
	if now - (lastJoin[player.UserId] or 0) < 5 then return false, "Please wait before trying another server." end
	lastJoin[player.UserId] = now
	if typeof(jobId) ~= "string" or #jobId < 1 or #jobId > 128 or jobId == game.JobId then
		return false, "Invalid server selection."
	end
	local ok, value = pcall(function() return serverMap:GetAsync(jobId) end)
	if not ok or typeof(value) ~= "table" then return false, "That server is no longer available." end
	if value.PlaceId ~= game.PlaceId or value.JobId ~= jobId
		or typeof(value.PlayerCount) ~= "number" or value.PlayerCount >= MAX_PLAYERS
		or os.time() - (tonumber(value.UpdatedAt) or 0) > ENTRY_TTL_SECONDS then
		return false, "That public server cannot be joined."
	end
	local teleported, err = pcall(function()
		TeleportService:TeleportToPlaceInstance(game.PlaceId, jobId, player)
	end)
	if not teleported then
		warn("MYTHIC SUMMIT: public server teleport failed:", err)
		return false, "Teleport failed. Please try another server."
	end
	return true, "Joining server."
end

Players.PlayerRemoving:Connect(function(player)
	lastRequest[player.UserId] = nil
	lastJoin[player.UserId] = nil
end)

function Service.Init()
	if not serverMap or not isPublicServer() then return end
	publishPresence()
	Players.PlayerAdded:Connect(schedulePresence)
	Players.PlayerRemoving:Connect(function()
		task.defer(schedulePresence)
	end)
	task.spawn(function()
		while game.JobId ~= "" and game.PrivateServerId == "" do
			task.wait(HEARTBEAT_SECONDS)
			publishPresence()
		end
	end)
end

return Service
