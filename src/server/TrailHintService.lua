--!strict
-- Trail Hint is a 10-minute, mystery-only clue. Only developer-tagged MysteryHint
-- points can provide hints; route obstacles and checkpoint progression are excluded.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local ServerStorage = game:GetService("ServerStorage")
local HttpService = game:GetService("HttpService")

local Session = require(script.Parent.ProfileSessionCoordinator)
local Inventory = require(script.Parent.ConsumableInventoryService)

local Service = {}
local remotes: Folder
local useRemote: RemoteFunction
local hintContent: Folder
local pending: {[Player]: {{UseId: string, ItemId: string, CreatedAt: number, MysteryId: string?}}} = {}
local busy: {[Player]: boolean} = {}
local lastUse: {[Player]: number} = {}
local USE_COOLDOWN = 3
local HINT_DURATION = 10 * 60
local MAX_DISTANCE = 85
local MAX_HINT_CHARACTERS = 240

local function getHintText(mysteryId: string): string?
	local value = hintContent and hintContent:FindFirstChild(mysteryId)
	if not value or not value:IsA("StringValue") then return nil end
	local hintText = value.Value
	local ok, characters = pcall(utf8.len, hintText)
	if not ok or typeof(characters) ~= "number" or characters < 1 or characters > MAX_HINT_CHARACTERS then
		return nil
	end
	return hintText
end

local function nearestMysteryHint(player: Player): (BasePart?, string?, string?)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then return nil, nil, nil end
	local bestPart: BasePart? = nil
	local bestText: string? = nil
	local bestId: string? = nil
	local bestDistance = MAX_DISTANCE
	for _, instance in CollectionService:GetTagged("MysteryHintPoint") do
		if instance:IsA("BasePart") then
			local mysteryId = instance:GetAttribute("MysteryId")
			local hintText = if typeof(mysteryId) == "string" then getHintText(mysteryId) else nil
			if typeof(mysteryId) == "string" and #mysteryId > 0 and #mysteryId <= 64
				and typeof(hintText) == "string" then
					local distance = (root.Position - instance.Position).Magnitude
					if distance < bestDistance then
						bestDistance = distance
						bestPart = instance
						bestText = hintText
						bestId = mysteryId
					end
				end
			end
		end
	end
	return bestPart, bestText, bestId
end

local function mysteryHintById(player: Player, mysteryId: string): (BasePart?, string?, string?)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then return nil, nil, nil end
	for _, instance in CollectionService:GetTagged("MysteryHintPoint") do
		if instance:IsA("BasePart") and instance:GetAttribute("MysteryId") == mysteryId
			and (root.Position - instance.Position).Magnitude <= MAX_DISTANCE then
			local hintText = getHintText(mysteryId)
			if hintText then return instance, hintText, mysteryId end
		end
	end
	return nil, nil, nil
end

local function clearHint(player: Player, useId: string)
	if player:GetAttribute("ActiveTrailHintId") ~= useId then return end
	player:SetAttribute("ActiveTrailHintId", nil)
	player:SetAttribute("TrailHintText", nil)
	player:SetAttribute("TrailHintMysteryId", nil)
	player:SetAttribute("TrailHintExpiresAt", nil)
end

local function completePending(player: Player, useId: string): boolean
	return Inventory.CompleteEffect(player, "trail_hint", useId)
end

local function applyEffect(player: Player, effect: {UseId: string, ItemId: string, CreatedAt: number, MysteryId: string?}): boolean
	if not Session.IsReady(player) or effect.ItemId ~= "trail_hint" then return false end
	local expiresAt = effect.CreatedAt + HINT_DURATION
	if expiresAt <= os.time() then
		return completePending(player, effect.UseId)
	end
	if player:GetAttribute("ActiveTrailHintId") == effect.UseId then
		return completePending(player, effect.UseId)
	end
	if player:GetAttribute("ActiveTrailHintId") ~= nil then return false end

	local _part, hintText, mysteryId
	if effect.MysteryId then
		_part, hintText, mysteryId = mysteryHintById(player, effect.MysteryId)
	else
		_part, hintText, mysteryId = nearestMysteryHint(player)
	end
	if not hintText or not mysteryId then return false end
	player:SetAttribute("ActiveTrailHintId", effect.UseId)
	player:SetAttribute("TrailHintText", hintText)
	player:SetAttribute("TrailHintMysteryId", mysteryId)
	player:SetAttribute("TrailHintExpiresAt", expiresAt)
	task.delay(math.max(0, expiresAt - os.time()), function()
		if player.Parent == Players then clearHint(player, effect.UseId) end
	end)
	return completePending(player, effect.UseId)
end

local function retryPending(player: Player)
	local effects = pending[player]
	if not effects or not Session.IsReady(player) then return end
	for index = #effects, 1, -1 do
		local effect = effects[index]
		if effect.ItemId == "trail_hint" and applyEffect(player, effect) then
			table.remove(effects, index)
		end
	end
	if #effects == 0 then pending[player] = nil end
	player:SetAttribute("TrailHintPending", pending[player] ~= nil and #pending[player] > 0)
end

local function loadPending(player: Player)
	if not Session.WaitForReady(player) then return end
	player:SetAttribute("TrailHintDataReady", false)
	local effects = Inventory.GetPendingEffects(player)
	if not effects then
		task.delay(5, function() if player.Parent == Players then loadPending(player) end end)
		return
	end
	local trailEffects = {}
	for _, effect in effects do
		if effect.ItemId == "trail_hint" then table.insert(trailEffects, effect) end
	end
	if #trailEffects > 0 then pending[player] = trailEffects end
	player:SetAttribute("TrailHintPending", #trailEffects > 0)
	player:SetAttribute("TrailHintDataReady", true)
	retryPending(player)
end

function Service.Init()
	hintContent = ServerStorage:FindFirstChild("MysteryHintContent") or Instance.new("Folder")
	hintContent.Name = "MysteryHintContent"
	hintContent.Parent = ServerStorage
	remotes = ReplicatedStorage:FindFirstChild("TrailHintRemotes") or Instance.new("Folder")
	remotes.Name = "TrailHintRemotes"
	remotes.Parent = ReplicatedStorage
	useRemote = remotes:FindFirstChild("Use") or Instance.new("RemoteFunction")
	useRemote.Name = "Use"
	useRemote.Parent = remotes

	useRemote.OnServerInvoke = function(player)
		if not Session.IsReady(player) or player:GetAttribute("TrailHintDataReady") ~= true then return {ok = false, message = "Trail Hint inventory is still loading."} end
		if busy[player] then return {ok = false, message = "Please wait."} end
		local now = os.clock()
		if now - (lastUse[player] or 0) < USE_COOLDOWN then
			return {ok = false, message = "Please wait before using another hint."}
		end
		if player:GetAttribute("ActiveTrailHintId") ~= nil then
			return {ok = false, message = "A mystery hint is already active."}
		end
		if pending[player] and #pending[player] > 0 then
			return {ok = false, message = "Your previous Trail Hint is still being restored."}
		end
		local _part, hintText, mysteryId = nearestMysteryHint(player)
		if not hintText or not mysteryId then
			return {ok = false, message = "Move closer to a hidden mystery before using a Trail Hint."}
		end

		busy[player] = true
		lastUse[player] = now
		local useId = HttpService:GenerateGUID(false)
		local consumed, newlyConsumed = Inventory.Consume(player, "trail_hint", useId, {MysteryId = mysteryId})
		if not consumed or not newlyConsumed then
			busy[player] = nil
			return {ok = false, message = "No Trail Hints available or inventory is unavailable."}
		end
		local effect = {UseId = useId, ItemId = "trail_hint", CreatedAt = os.time(), MysteryId = mysteryId}
		local applied = applyEffect(player, effect)
		if not applied then
			pending[player] = pending[player] or {}
			table.insert(pending[player], effect)
			player:SetAttribute("TrailHintPending", true)
			busy[player] = nil
			return {ok = true, message = "Trail Hint saved. It will appear when the mystery is in range."}
		end
		busy[player] = nil
		return {ok = true, message = "Mystery hint activated for 10 minutes."}
	end

	Players.PlayerAdded:Connect(function(player)
		player:SetAttribute("TrailHintDataReady", false)
		task.spawn(loadPending, player)
		player.CharacterAdded:Connect(function()
			task.delay(2, function() retryPending(player) end)
		end)
	end)
	for _, player in Players:GetPlayers() do
		player:SetAttribute("TrailHintDataReady", false)
		task.spawn(loadPending, player)
		player.CharacterAdded:Connect(function()
			task.delay(2, function() retryPending(player) end)
		end)
	end
	Players.PlayerRemoving:Connect(function(player)
		pending[player] = nil
		busy[player] = nil
		lastUse[player] = nil
	end)

	task.spawn(function()
		while true do
			task.wait(5)
			for player in pending do
				retryPending(player)
			end
		end
	end)
end

return Service
