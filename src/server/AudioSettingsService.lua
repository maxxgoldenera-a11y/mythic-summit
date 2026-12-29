--!strict
-- Persistent audio preferences are stored inside the player's already-fenced
-- profile. The client never writes to DataStore directly.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local PlayerDataService = require(script.Parent.PlayerDataService)

local Service = {}
local lastSave: {[number]: number} = {}
local SAVE_COOLDOWN = 5

local remotes = ReplicatedStorage:FindFirstChild("MythicAudioSettingsRemotes") :: Folder?
if not remotes then
	remotes = Instance.new("Folder")
	remotes.Name = "MythicAudioSettingsRemotes"
	remotes.Parent = ReplicatedStorage
end
local getSettings = remotes:FindFirstChild("Get") :: RemoteFunction?
if not getSettings then
	getSettings = Instance.new("RemoteFunction")
	getSettings.Name = "Get"
	getSettings.Parent = remotes
end
local saveSettings = remotes:FindFirstChild("Save") :: RemoteFunction?
if not saveSettings then
	saveSettings = Instance.new("RemoteFunction")
	saveSettings.Name = "Save"
	saveSettings.Parent = remotes
end

getSettings.OnServerInvoke = function(player: Player)
	local deadline = os.clock() + 20
	while player.Parent == Players and not PlayerDataService.IsLoaded(player) and os.clock() < deadline do
		task.wait(0.1)
	end
	return PlayerDataService.GetAudioSettings(player)
end

saveSettings.OnServerInvoke = function(player: Player, settings: any)
	local now = os.clock()
	if now - (lastSave[player.UserId] or 0) < SAVE_COOLDOWN then
		return false, "Please wait before saving audio settings again."
	end
	lastSave[player.UserId] = now
	local saved = PlayerDataService.SetAudioSettings(player, settings)
	return saved, if saved then "Audio settings saved." else "Audio settings could not be saved."
end

function Service.Init()
	Players.PlayerRemoving:Connect(function(player) lastSave[player.UserId] = nil end)
end

return Service
