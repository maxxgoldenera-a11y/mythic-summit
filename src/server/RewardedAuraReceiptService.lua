--!strict
-- Permanent Rewarded Video Aura entitlement through the shared Developer Product router.
-- The Aura ownership flag is the durable, idempotent grant; the global receipt ledger
-- is completed only after AuraService confirms the profile write.
local Players = game:GetService("Players")
local Config = require(script.Parent.Config)
local Session = require(script.Parent.ProfileSessionCoordinator)
local Ledger = require(script.Parent.DeveloperProductReceiptLedger)
local AuraService = require(script.Parent.AuraService)

local Service = {}

local function processReceipt(receiptInfo: any): Enum.ProductPurchaseDecision
	local auraId = Config.RewardedAuraId
	-- This entitlement is exclusive to rewarded-video completion. A direct
	-- Robux purchase of the same Developer Product must never grant the Aura.
	if receiptInfo.ProductPurchaseChannel ~= Enum.ProductPurchaseChannel.AdReward
		or typeof(auraId) ~= "string" or auraId == ""
		or receiptInfo.ProductId ~= Config.RewardedAuraProductId then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local player = Players:GetPlayerByUserId(receiptInfo.PlayerId)
	if not player or not Session.IsReady(player) then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	local status = Ledger.GetStatus(receiptInfo)
	if status == "Completed" then
		return Enum.ProductPurchaseDecision.PurchaseGranted
	elseif status ~= "Pending" then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	-- GrantAura persists Owned[auraId] = true in the player's fenced Aura profile.
	-- Repeating this after a crash is naturally idempotent: ownership is a boolean.
	if not AuraService.GrantAura(player, auraId) then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	if not Ledger.MarkCompleted(receiptInfo) then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	return Enum.ProductPurchaseDecision.PurchaseGranted
end

function Service.RegisterWithRouter(router: any)
	local productId = Config.RewardedAuraProductId
	local auraId = Config.RewardedAuraId
	if typeof(productId) == "number" and productId > 0
		and typeof(auraId) == "string" and auraId ~= "" then
		if not router.RegisterProduct(productId, processReceipt) then
			warn("MYTHIC SUMMIT: failed to register Rewarded Ad Aura product", productId)
		end
	else
		-- Intentionally dormant until the Aura identity and Developer Product ID are approved.
		warn("MYTHIC SUMMIT: Rewarded Ad Aura receipt handler is not configured")
	end
end

return Service
