--!strict
-- Developer Product receipts: grant only server-configured products.
-- Per-user UpdateAsync stores the receipt ID and lifetime donor total atomically.
local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")
local DataStoreService = game:GetService("DataStoreService")
local Config = require(script.Parent.Config)

local ReceiptService = {}
local donorLedger = DataStoreService:GetDataStore(Config.DataStores.DonationReceipts)
local donorRankings = DataStoreService:GetOrderedDataStore(Config.DataStores.DonorTotals)

local function processReceipt(receiptInfo)
	local player = Players:GetPlayerByUserId(receiptInfo.PlayerId)
	if not player then return Enum.ProductPurchaseDecision.NotProcessedYet end

	local amount = Config.DonationProducts[receiptInfo.ProductId]
	if typeof(amount) ~= "number" or amount <= 0 then
		warn("MYTHIC SUMMIT: unconfigured donation product", receiptInfo.ProductId)
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	local key = "user_" .. tostring(receiptInfo.PlayerId)
	local purchaseId = tostring(receiptInfo.PurchaseId)
	local ok, ledger = pcall(function()
		return donorLedger:UpdateAsync(key, function(old)
			local data = if typeof(old) == "table" then old else {Total=0, Receipts={}}
			data.Receipts = if typeof(data.Receipts) == "table" then data.Receipts else {}
			if data.Receipts[purchaseId] then return data end
			data.Total = math.max(0, tonumber(data.Total) or 0) + amount
			data.Receipts[purchaseId] = true
			return data
		end)
	end)
	if not ok or typeof(ledger) ~= "table" then
		warn("MYTHIC SUMMIT: donation ledger update failed", receiptInfo.PlayerId, ledger)
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	local rankOk, rankErr = pcall(function()
		donorRankings:SetAsync(tostring(receiptInfo.PlayerId), math.floor(ledger.Total))
	end)
	if not rankOk then
		warn("MYTHIC SUMMIT: donor ranking update failed", receiptInfo.PlayerId, rankErr)
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	player:SetAttribute("LifetimeDonatedRobux", math.floor(ledger.Total))
	return Enum.ProductPurchaseDecision.PurchaseGranted
end

function ReceiptService.Init()
	MarketplaceService.ProcessReceipt = processReceipt
end

return ReceiptService
