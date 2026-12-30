--!strict
-- TextService-filtered, one-note-per-player Summit Memory Billboard.
-- Player note records are session-fenced; the OrderedDataStore is only a discovery index.
local Players = game:GetService("Players")
local DataStoreService = require(script.Parent.LocalTestDataStores)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local TextService = game:GetService("TextService")

local Config = require(script.Parent.Config)
local Session = require(script.Parent.ProfileSessionCoordinator)

local Service = {}
local noteStore = DataStoreService:GetDataStore(Config.DataStores.SummitMemories)
local indexStore = DataStoreService:GetOrderedDataStore(Config.DataStores.SummitMemoryIndex)
local openRemote: RemoteEvent
local requestRemote: RemoteFunction
local connections: {[Instance]: RBXScriptConnection} = {}
local lastRequest: {[Player]: number} = {}
local lastSave: {[Player]: number} = {}
local inFlight: {[Player]: boolean} = {}
local nameCache: {[number]: string} = {}
local boardCache: {any}? = nil
local boardCacheAt = 0

local MAX_NOTE_CHARACTERS = 180
local BOARD_LIMIT = 20
local REQUEST_COOLDOWN = 1.5
local SAVE_COOLDOWN = 15
local BOARD_CACHE_SECONDS = 30

local function getUsername(userId: number): string
	if nameCache[userId] then return nameCache[userId] end
	local ok, name = pcall(function() return Players:GetNameFromUserIdAsync(userId) end)
	local result = if ok and typeof(name) == "string" then name else ("Player " .. tostring(userId))
	nameCache[userId] = result
	return result
end

local function validText(text: any): boolean
	if typeof(text) ~= "string" then return false end
	local ok, count = pcall(utf8.len, text)
	return ok and typeof(count) == "number" and count >= 1 and count <= MAX_NOTE_CHARACTERS
		and #text <= 800
end

local function filterPublicText(player: Player, text: string): (boolean, string?)
	local ok, result = pcall(function()
		local filterResult = TextService:FilterStringAsync(text, player.UserId, Enum.TextFilterContext.PublicChat)
		return filterResult:GetNonChatStringForBroadcastAsync()
	end)
	if not ok or typeof(result) ~= "string" or result == "" then
		warn("MYTHIC SUMMIT: Summit Memory text filtering failed", player.UserId, result)
		return false, nil
	end
	return true, result
end

local function updateIndex(player: Player, generation: number, timestamp: number): boolean
	for attempt = 1, 3 do
		local ok, result = pcall(function()
			return indexStore:UpdateAsync(tostring(player.UserId), function()
				if not Session.IsReady(player) or Session.GetGeneration(player) ~= generation then return nil end
				return timestamp
			end)
		end)
		if ok and tonumber(result) == timestamp then return true end
		warn("MYTHIC SUMMIT: Summit Memory index write failed", player.UserId, attempt, result)
		if not Session.IsReady(player) or Session.GetGeneration(player) ~= generation then return false end
		task.wait(attempt)
	end
	return false
end

local function getOwnNote(player: Player): (string?, string?)
	local generation = Session.GetGeneration(player)
	if not generation then return nil, "Profile session unavailable" end
	local ok, raw = pcall(function()
		return noteStore:GetAsync(tostring(player.UserId))
	end)
	if not ok then return nil, "Your Summit Memory is temporarily unavailable" end
	if not Session.IsReady(player) or Session.GetGeneration(player) ~= generation then
		return nil, "Profile session changed"
	end
	if typeof(raw) ~= "table" or raw.SessionGeneration ~= generation then
		return nil, "Summit Memory data is not ready"
	end
	return if typeof(raw.Text) == "string" then raw.Text else "", nil
end

local function getBoard(player: Player): ({any}?, string?)
	if boardCache and os.clock() - boardCacheAt < BOARD_CACHE_SECONDS then
		return table.clone(boardCache), nil
	end
	local generation = Session.GetGeneration(player)
	if not generation then return nil, "Profile session unavailable" end
	local ok, pages = pcall(function()
		return indexStore:GetSortedAsync(false, BOARD_LIMIT)
	end)
	if not ok then
		warn("MYTHIC SUMMIT: Summit Memory index read failed", pages)
		return nil, "Summit Memory board is temporarily unavailable"
	end
	local pageOk, page = pcall(function() return pages:GetCurrentPage() end)
	if not pageOk or typeof(page) ~= "table" then return nil, "Summit Memory board is temporarily unavailable" end

	local entries = {}
	for _, item in page do
		if not Session.IsReady(player) or Session.GetGeneration(player) ~= generation then
			return nil, "Profile session changed"
		end
		local userId = tonumber(item.key)
		local updatedAt = tonumber(item.value)
		if userId and userId > 0 and updatedAt and updatedAt > 0 then
			local noteOk, note = pcall(function() return noteStore:GetAsync(tostring(userId)) end)
			if not noteOk then return nil, "Summit Memory board is temporarily unavailable" end
			if typeof(note) == "table" and typeof(note.Text) == "string" and note.Text ~= "" then
				table.insert(entries, {
					UserId = userId,
					Name = getUsername(userId),
					Text = note.Text,
					UpdatedAt = tonumber(note.UpdatedAt) or updatedAt,
				})
			end
		end
	end
	boardCache = entries
	boardCacheAt = os.clock()
	return table.clone(entries), nil
end

local function saveNote(player: Player, rawText: string): (boolean, string)
	if not validText(rawText) then return false, "Write a note between 1 and 180 characters." end
	local generation = Session.GetGeneration(player)
	if not generation or not Session.IsReady(player) then return false, "Profile session unavailable" end
	local filteredOk, filtered = filterPublicText(player, rawText)
	if not filteredOk or not filtered then return false, "Your note could not be approved. Please revise it." end
	local now = os.time()
	local ok, result = pcall(function()
		return noteStore:UpdateAsync(tostring(player.UserId), function(old)
			if not Session.IsReady(player) or Session.GetGeneration(player) ~= generation then return nil end
			if typeof(old) ~= "table" or old.SessionGeneration ~= generation then return nil end
			return {SessionGeneration = generation, Text = filtered, UpdatedAt = now}
		end)
	end)
	if not ok or typeof(result) ~= "table" or result.SessionGeneration ~= generation
		or result.Text ~= filtered then
		warn("MYTHIC SUMMIT: Summit Memory note save failed", player.UserId, result)
		return false, "Your note could not be saved. Please try again."
	end
	if not Session.IsReady(player) or Session.GetGeneration(player) ~= generation then
		return false, "Profile session changed"
	end
	boardCache = nil
	if not updateIndex(player, generation, now) then
		task.delay(60, function()
			if Session.IsReady(player) and Session.GetGeneration(player) == generation then
				updateIndex(player, generation, now)
			end
		end)
		return true, "Note saved. Board indexing is retrying."
	end
	return true, "Summit Memory saved."
end

local function deleteNote(player: Player): (boolean, string)
	local generation = Session.GetGeneration(player)
	if not generation or not Session.IsReady(player) then return false, "Profile session unavailable" end
	local ok, result = pcall(function()
		return noteStore:UpdateAsync(tostring(player.UserId), function(old)
			if not Session.IsReady(player) or Session.GetGeneration(player) ~= generation then return nil end
			if typeof(old) ~= "table" or old.SessionGeneration ~= generation then return nil end
			return {SessionGeneration = generation, Text = "", UpdatedAt = 0}
		end)
	end)
	if not ok or typeof(result) ~= "table" or result.SessionGeneration ~= generation or result.Text ~= "" then
		return false, "Your note could not be deleted. Please try again."
	end
	if not updateIndex(player, generation, 0) then
		warn("MYTHIC SUMMIT: Summit Memory index removal failed", player.UserId)
	end
	boardCache = nil
	return true, "Your Summit Memory was deleted."
end

local function isNearBoard(player: Player, part: BasePart, prompt: ProximityPrompt): boolean
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return root ~= nil and root:IsA("BasePart")
		and (root.Position - part.Position).Magnitude <= math.max(0, prompt.MaxActivationDistance) + 4
end

local function registerBoard(instance: Instance)
	if connections[instance] then return end
	if not instance:IsA("BasePart") then
		warn("SummitMemoryBoard tag must be applied to a BasePart:", instance:GetFullName())
		return
	end
	local prompt = instance:FindFirstChildWhichIsA("ProximityPrompt")
	if not prompt then
		warn("SummitMemoryBoard is missing a ProximityPrompt:", instance:GetFullName())
		return
	end
	connections[instance] = prompt.Triggered:Connect(function(player)
		if Session.IsReady(player) and isNearBoard(player, instance, prompt) then
			openRemote:FireClient(player)
		end
	end)
end

function Service.Init()
	local remotes = ReplicatedStorage:FindFirstChild("SummitMemoryRemotes") or Instance.new("Folder")
	remotes.Name = "SummitMemoryRemotes"
	remotes.Parent = ReplicatedStorage
	openRemote = remotes:FindFirstChild("Open") or Instance.new("RemoteEvent")
	openRemote.Name = "Open"
	openRemote.Parent = remotes
	requestRemote = remotes:FindFirstChild("Request") or Instance.new("RemoteFunction")
	requestRemote.Name = "Request"
	requestRemote.Parent = remotes

	requestRemote.OnServerInvoke = function(player, action, value)
		if not Session.IsReady(player) or typeof(action) ~= "string" then
			return {ok = false, message = "Profile session unavailable"}
		end
		if inFlight[player] then return {ok = false, message = "Please wait for the previous request"} end
		local now = os.clock()
		if now - (lastRequest[player] or 0) < REQUEST_COOLDOWN then
			return {ok = false, message = "Please wait before requesting again"}
		end
		lastRequest[player] = now
		inFlight[player] = true
		local success, response = pcall(function()
			if action == "Get" then
				local entries, boardError = getBoard(player)
				local ownText, ownError = getOwnNote(player)
				if not entries or ownText == nil then
					return {ok = false, message = boardError or ownError or "Board unavailable"}
				end
				return {ok = true, entries = entries, ownText = ownText}
			elseif action == "Save" then
				if typeof(value) ~= "string" then return {ok = false, message = "Invalid note"} end
				if now - (lastSave[player] or 0) < SAVE_COOLDOWN then
					return {ok = false, message = "Please wait before editing your note again"}
				end
				local saved, message = saveNote(player, value)
				if saved then lastSave[player] = now end
				return {ok = saved, message = message}
			elseif action == "Delete" then
				local deleted, message = deleteNote(player)
				return {ok = deleted, message = message}
			end
			return {ok = false, message = "Unknown action"}
		end)
		inFlight[player] = nil
		if not success or typeof(response) ~= "table" then
			warn("MYTHIC SUMMIT: Summit Memory request failed", player.UserId, response)
			return {ok = false, message = "Summit Memory is temporarily unavailable"}
		end
		return response
	end

	for _, instance in CollectionService:GetTagged("SummitMemoryBoard") do registerBoard(instance) end
	CollectionService:GetInstanceAddedSignal("SummitMemoryBoard"):Connect(registerBoard)
	CollectionService:GetInstanceRemovedSignal("SummitMemoryBoard"):Connect(function(instance)
		local connection = connections[instance]
		if connection then connection:Disconnect() end
		connections[instance] = nil
	end)
	Players.PlayerRemoving:Connect(function(player)
		lastRequest[player] = nil
		lastSave[player] = nil
		inFlight[player] = nil
	end)
end

return Service
