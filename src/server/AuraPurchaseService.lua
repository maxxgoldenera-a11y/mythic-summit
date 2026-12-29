--!strict
-- Server-authoritative entitlement checks for Hybrid Aura ownership.
local MarketplaceService = game:GetService("MarketplaceService")
local Config = require(script.Parent.Config)
local Session = require(script.Parent.ProfileSessionCoordinator)
local AuraConfig = require(script.Parent.AuraConfig)

local AuraPurchaseService = {}
local cache: {[number]: {[string]: boolean}} = {}
local entitlementKnown: {[number]: boolean} = {}
local refreshRevision: {[Player]: number} = {}

local function ownsPass(userId: number, passId: number): (boolean, boolean)
	if passId <= 0 then return false, true end
	local ok, result = pcall(function()
		return MarketplaceService:UserOwnsGamePassAsync(userId, passId)
	end)
	if not ok then
		warn("MYTHIC SUMMIT: Aura pass verification failed", userId, result)
		return false, false
	end
	return result == true, true
end

function AuraPurchaseService.Refresh(player: Player): {[string]: boolean}
	local userId = player.UserId
	local generation = Session.GetGeneration(player)
	if not generation then return cache[userId] or {} end
	local revision = (refreshRevision[player] or 0) + 1
	refreshRevision[player] = revision
	local entitlements: {[string]: boolean} = {}
	local allVerified = true
	local premiumId = Config.GamePasses.Aura
	local premiumOwned, premiumVerified = ownsPass(player.UserId, premiumId)
	entitlements.Premium = premiumOwned
	allVerified = allVerified and premiumVerified
	for auraId, passKey in AuraConfig.MythicPassKeys do
		local passId = Config.MythicGamePasses[passKey] or 0
		local owned, verified = ownsPass(player.UserId, passId)
		entitlements[auraId] = owned
		allVerified = allVerified and verified
	end
	-- Marketplace ownership checks yield. A later refresh or PlayerRemoving may
	-- overtake this call; only the latest refresh for a still-connected player may publish.
	if player.Parent ~= game:GetService("Players") or refreshRevision[player] ~= revision
		or not Session.IsReady(player) or Session.GetGeneration(player) ~= generation then
		return cache[userId] or {}
	end
	if not allVerified then
		-- Unknown is not equivalent to "not owned". Fail closed for access while
		-- preserving the last known selection and cached values for diagnostics.
		entitlementKnown[userId] = false
		return cache[userId] or {}
	end
	cache[userId] = entitlements
	entitlementKnown[userId] = true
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
	if entitlementKnown[player.UserId] ~= true or not entitlements then return false end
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
		refreshRevision[player] = nil
		cache[player.UserId] = nil
		entitlementKnown[player.UserId] = nil
	end)
end

return AuraPurchaseService
