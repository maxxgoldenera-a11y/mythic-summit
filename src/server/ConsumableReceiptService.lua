--!strict
-- Routes configured repeatable consumable products to the atomic inventory ledger.
local Players = game:GetService("Players")
local Config = require(script.Parent.Config)
local Session = require(script.Parent.ProfileSessionCoordinator)
local Ledger = require(script.Parent.DeveloperProductReceiptLedger)
local Inventory = require(script.Parent.ConsumableInventoryService)

local Service = {}

local function processReceipt(receiptInfo: any): Enum.ProductPurchaseDecision
	local itemId = Config.ConsumableProducts[receiptInfo.ProductId]
	if itemId ~= "revive" and itemId ~= "trail_hint" then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local player = Players:GetPlayerByUserId(receiptInfo.PlayerId)
	if not player or not Session.IsReady(player) then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	local status = Ledger.GetStatus(receiptInfo)
	if status == "Completed" then
		-- Recover a best-effort marker cleanup after a previous completed receipt.
		Inventory.AcknowledgeReceipt(player, receiptInfo)
		return Enum.ProductPurchaseDecision.PurchaseGranted
	elseif status ~= "Pending" then
		-- An unavailable or conflicting ledger read is never a fresh purchase.
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	-- Inventory UpdateAsync atomically deduplicates PurchaseId and increments
	-- the balance. This remains safe if the global completion write later fails.
	if not Inventory.Grant(player, receiptInfo, itemId) then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	if not Ledger.MarkCompleted(receiptInfo) then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	-- The global receipt is now authoritative; compact the per-player inventory.
	Inventory.AcknowledgeReceipt(player, receiptInfo)
	return Enum.ProductPurchaseDecision.PurchaseGranted
end

function Service.RegisterWithRouter(router: any)
	for productId, itemId in Config.ConsumableProducts do
		if itemId == "revive" or itemId == "trail_hint" then
			if not router.RegisterProduct(productId, processReceipt) then
				warn("MYTHIC SUMMIT: failed to register consumable product", productId, itemId)
			end
		else
			warn("MYTHIC SUMMIT: invalid consumable product mapping", productId, itemId)
		end
	end
end

return Service
