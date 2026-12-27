--!strict
-- Server-authoritative entitlement checks for Hybrid Aura ownership.
local MarketplaceService = game:GetService("MarketplaceService")
local Config = require(script.Parent.Config)
local AuraConfig = require(script.Parent.AuraConfig)

local AuraPurchaseService = {}
local cache: {[number]: {[string]: boolean}} = {}

local function ownsPass(userId: number, passId: number): boolean
	if passId <= 0 then return false end
	local ok, result = pcall(function()
		return MarketplaceService:UserOwnsGamePassAsync(userId, passId)
	end)
	if not ok then
		warn("MYTHIC SUMMIT: Aura pass verification failed", userId, result)
		return false
	end
	return result == true
end

function AuraPurchaseService.Refresh(player: Player): {[string]: boolean}
	local entitlements: {[string]: boolean} = {}
	local premiumId = Config.GamePasses.Aura
	entitlements.Premium = ownsPass(player.UserId, premiumId)
	for auraId, passKey in AuraConfig.MythicPassKeys do
		local passId = Config.MythicGamePasses[passKey] or 0
		entitlements[auraId] = ownsPass(player.UserId, passId)
	end
	cache[player.UserId] = entitlements
	player:SetAttribute("HasPremiumAura", entitlements.Premium)
	for auraId, owned in entitlements do
		if auraId ~= "Premium" then
			player:SetAttribute("OwnsAura_" .. auraId, owned)
		end
	end
	return entitlements
end

function AuraPurchaseService.HasAura(player: Player, definition): boolean
	local entitlements = cache[player.UserId]
	if not entitlements then return false end
	if definition.Tier == "Premium" then return entitlements.Premium == true end
	if definition.Tier == "Mythic" and definition.Acquisition == "MythicPass" then
		return entitlements[definition.Id] == true
	end
	return false
end

function AuraPurchaseService.Init()
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, _passId, purchased)
		if purchased then
			task.spawn(AuraPurchaseService.Refresh, player)
		end
	end)
	game:GetService("Players").PlayerRemoving:Connect(function(player)
		cache[player.UserId] = nil
	end)
end

return AuraPurchaseService
