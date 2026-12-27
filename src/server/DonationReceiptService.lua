--!strict
-- Developer Product receipts: grant only server-configured products.
-- Per-user UpdateAsync stores the receipt ID and lifetime donor total atomically.
local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")
local DataStoreService = game:GetService("DataStoreService")
local Config = require(script.Parent.Config)
local Session = require(script.Parent.ProfileSessionCoordinator)

local ReceiptService = {}
local donorLedger = DataStoreService:GetDataStore(Config.DataStores.DonationReceipts)
local donorRankings = DataStoreService:GetOrderedDataStore(Config.DataStores.DonorTotals)

local function processReceipt(receiptInfo)
	local player = Players:GetPlayerByUserId(receiptInfo.PlayerId)
	if not player or not Session.IsReady(player) then return Enum.ProductPurchaseDecision.NotProcessedYet end
	local generation = Session.GetGeneration(player)
	if not generation then return Enum.ProductPurchaseDecision.NotProcessedYet end

	local amount = Config.DonationProducts[receiptInfo.ProductId]
	if typeof(amount) ~= "number" or amount <= 0 then
		warn("MYTHIC SUMMIT: unconfigured donation product", receiptInfo.ProductId)
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	local key = "user_" .. tostring(receiptInfo.PlayerId)
	local purchaseId = tostring(receiptInfo.PurchaseId)
	local ok, ledger = pcall(function()
		return donorLedger:UpdateAsync(key, function(old)
			if typeof(old) ~= "table" or old.SessionGeneration ~= generation then return nil end
			local data = table.clone(old)
			data.Receipts = if typeof(data.Receipts) == "table" then table.clone(data.Receipts) else {}
			if data.Receipts[purchaseId] then return data end
			data.Total = math.max(0, tonumber(data.Total) or 0) + amount
			data.Receipts[purchaseId] = true
			data.SessionGeneration = generation
			return data
		end)
	end)
	if not ok or typeof(ledger) ~= "table" or ledger.SessionGeneration ~= generation then
		warn("MYTHIC SUMMIT: donation ledger update failed", receiptInfo.PlayerId, ledger)
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	local rankOk, rankErr = pcall(function()
		donorRankings:UpdateAsync(tostring(receiptInfo.PlayerId), function(old)
			return math.max(0, math.floor(tonumber(old) or 0), math.floor(tonumber(ledger.Total) or 0))
		end)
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
