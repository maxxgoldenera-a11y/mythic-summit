--!strict
-- Server-side Game Pass verification and cosmetic entitlement attributes.
local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")
local Config = require(script.Parent.Config)

local MonetizationService = {}
local cache: {[number]: {[string]: boolean}} = {}
local refreshRevision: {[Player]: number} = {}

local function owns(player: Player, passId: number): boolean?
	if passId <= 0 then return false end
	local ok, result = pcall(function()
		return MarketplaceService:UserOwnsGamePassAsync(player.UserId, passId)
	end)
	if not ok then
		warn("MYTHIC SUMMIT: pass ownership check failed", player.UserId, result)
		return nil
	end
	return result == true
end

function MonetizationService.Refresh(player: Player)
	local userId = player.UserId
	local revision = (refreshRevision[player] or 0) + 1
	refreshRevision[player] = revision
	local userCache: {[string]: boolean} = table.clone(cache[userId] or {})
	for name, passId in Config.GamePasses do
		local owned = owns(player, passId)
		-- A failed Marketplace query is unknown, not proof of non-ownership.
		-- Preserve the last successful result and leave a first-time result unset.
		if owned ~= nil then userCache[name] = owned end
	end
	-- Marketplace ownership checks yield. Do not republish stale results after a
	-- newer refresh or after the PlayerRemoving cleanup has run.
	if player.Parent ~= Players or refreshRevision[player] ~= revision then return end
	cache[userId] = userCache
	for name, owned in userCache do
		player:SetAttribute("Has" .. name, owned)
	end
end

function MonetizationService.HasPass(player: Player, name: string): boolean
	return cache[player.UserId] ~= nil and cache[player.UserId][name] == true
end

function MonetizationService.Init()
	Players.PlayerAdded:Connect(function(player)
		task.spawn(MonetizationService.Refresh, player)
	end)
	for _, player in Players:GetPlayers() do task.spawn(MonetizationService.Refresh, player) end
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
		if purchased then task.spawn(MonetizationService.Refresh, player) end
	end)
	Players.PlayerRemoving:Connect(function(player)
		refreshRevision[player] = nil
		cache[player.UserId] = nil
	end)
end

return MonetizationService
