--!strict
-- Optional inventory Revive: consumes one item only during a short death window.
-- CharacterAdded is already routed through CheckpointService, so the new character
-- returns to the player's last durable safe checkpoint rather than a paid shortcut.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")

local Session = require(script.Parent.ProfileSessionCoordinator)
local Inventory = require(script.Parent.ConsumableInventoryService)

local Service = {}
local WINDOW_SECONDS = 3.5
local busy: {[Player]: boolean} = {}
local activeUse: {[Player]: string} = {}
local pendingOnJoin: {[Player]: {{UseId: string, ItemId: string, CreatedAt: number, MysteryId: string?}}} = {}
local remote: RemoteFunction

local function finishEffect(player: Player, useId: string): boolean
	if not Session.IsReady(player) or player.Parent ~= Players then return false end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then return false end
	local deadline = os.clock() + 8
	while player.Parent == Players and Session.IsReady(player)
		and player:GetAttribute("CheckpointDataReady") ~= true and os.clock() < deadline do
		task.wait(0.1)
	end
	if player.Parent ~= Players or not Session.IsReady(player)
		or player:GetAttribute("CheckpointDataReady") ~= true then return false end
	local current = player.Character
	local currentHumanoid = current and current:FindFirstChildOfClass("Humanoid")
	if not currentHumanoid or currentHumanoid.Health <= 0 then return false end
	if not Inventory.CompleteEffect(player, "revive", useId) then return false end
	if activeUse[player] == useId then activeUse[player] = nil end
	player:SetAttribute("ReviveUsePending", false)
	player:SetAttribute("ReviveWindowActive", false)
	player:SetAttribute("ReviveNotice", "Revived at your saved checkpoint.")
	return true
end

local function onCharacter(player: Player, character: Model)
	local humanoid = character:WaitForChild("Humanoid", 10)
	if not humanoid or not humanoid:IsA("Humanoid") then return end
	if not activeUse[player] then player:SetAttribute("ReviveWindowActive", false) end
	humanoid.Died:Connect(function()
		if player.Parent ~= Players or not Session.IsReady(player) then return end
		local balance = tonumber(player:GetAttribute("Consumable_revive"))
		if balance == nil then balance = Inventory.GetBalance(player, "revive") end
		balance = balance or 0
		player:SetAttribute("ReviveWindowActive", balance > 0)
		player:SetAttribute("ReviveWindowExpiresAt", os.time() + math.ceil(WINDOW_SECONDS))
		player:SetAttribute("ReviveNotice", nil)
		if balance > 0 then
			task.delay(WINDOW_SECONDS, function()
				if player.Parent == Players and player.Character == character
					and player:GetAttribute("ReviveUsePending") ~= true then
					player:SetAttribute("ReviveWindowActive", false)
				end
			end)
		end
	end)
	local useId = activeUse[player]
	if useId then task.spawn(finishEffect, player, useId) end
	local pending = pendingOnJoin[player]
	if pending and #pending > 0 then
		task.spawn(function()
			for _, effect in pending do
				if player.Parent ~= Players or not Session.IsReady(player) then return end
				finishEffect(player, effect.UseId)
			end
			pendingOnJoin[player] = nil
		end)
	end
end

local function restorePending(player: Player)
	if not Session.WaitForReady(player) then return end
	local effects = Inventory.GetPendingEffects(player)
	if not effects then
		task.delay(5, function() if player.Parent == Players then restorePending(player) end end)
		return
	end
	local pending = {}
	for _, effect in effects do
		if effect.ItemId == "revive" then table.insert(pending, effect) end
	end
	if #pending == 0 then return end
	pendingOnJoin[player] = pending
	-- A successful rejoin already creates a fresh character. CheckpointService
	-- restores the durable checkpoint; acknowledge the interrupted revive only
	-- after that safe spawn is confirmed.
	task.spawn(function()
		for _, effect in pending do
			if player.Parent ~= Players or not Session.IsReady(player) then return end
			finishEffect(player, effect.UseId)
		end
		pendingOnJoin[player] = nil
	end)
end

function Service.Init()
	local folder = ReplicatedStorage:FindFirstChild("ReviveRemotes") or Instance.new("Folder")
	folder.Name = "ReviveRemotes"
	folder.Parent = ReplicatedStorage
	remote = folder:FindFirstChild("Use") or Instance.new("RemoteFunction")
	remote.Name = "Use"
	remote.Parent = folder

	remote.OnServerInvoke = function(player: Player)
		if not Session.IsReady(player) then return {ok=false, message="Player data is still loading."} end
		if busy[player] then return {ok=false, message="Please wait."} end
		if player:GetAttribute("ReviveWindowActive") ~= true
			or (tonumber(player:GetAttribute("ReviveWindowExpiresAt")) or 0) < os.time() then
			return {ok=false, message="The revive window has expired."}
		end
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if not humanoid or humanoid.Health > 0 then return {ok=false, message="Revive is only available after a fall."} end
		busy[player] = true
		local useId = HttpService:GenerateGUID(false)
		local consumed, newlyConsumed = Inventory.Consume(player, "revive", useId)
		if not consumed or not newlyConsumed then
			busy[player] = nil
			return {ok=false, message="No Revive item available."}
		end
		activeUse[player] = useId
		player:SetAttribute("ReviveUsePending", true)
		player:SetAttribute("ReviveWindowActive", false)
		local ok, err = pcall(function() player:LoadCharacterAsync() end)
		if not ok then
			warn("MYTHIC SUMMIT: Revive character load failed", player.UserId, err)
			busy[player] = nil
			return {ok=false, message="Revive was saved. Rejoin to recover at your checkpoint."}
		end
		local applied = finishEffect(player, useId)
		busy[player] = nil
		if not applied then
			return {ok=true, message="Revive saved. Your checkpoint recovery is still processing."}
		end
		return {ok=true, message="Revived at your saved checkpoint."}
	end

	local function setup(player: Player)
		player:SetAttribute("ReviveWindowActive", false)
		player.CharacterAdded:Connect(function(character) onCharacter(player, character) end)
		if player.Character then task.spawn(onCharacter, player, player.Character) end
		task.spawn(restorePending, player)
	end
	Players.PlayerAdded:Connect(setup)
	for _, player in Players:GetPlayers() do setup(player) end
	Players.PlayerRemoving:Connect(function(player)
		busy[player] = nil
		activeUse[player] = nil
		pendingOnJoin[player] = nil
	end)
end

return Service
