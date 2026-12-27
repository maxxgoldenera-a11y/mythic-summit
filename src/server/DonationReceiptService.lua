--!strict
-- Developer Product receipts: grant only server-configured products.
-- Receipt persistence is idempotent by PurchaseId.
local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")
local DataStoreService = game:GetService("DataStoreService")
local Config = require(script.Parent.Config)

local ReceiptService = {}
local receiptStore = DataStoreService:GetDataStore(Config.DataStores.DonationReceipts)
local donorStore = DataStoreService:GetOrderedDataStore(Config.DataStores.DonorTotals)

local function processReceipt(receiptInfo)
	local player = Players:GetPlayerByUserId(receiptInfo.PlayerId)
	if not player then return Enum.ProductPurchaseDecision.NotProcessedYet end
	local amount = Config.DonationProducts[receiptInfo.ProductId]
	if typeof(amount) ~= "number" or amount <= 0 then
		warn("MYTHIC SUMMIT: unconfigured donation product", receiptInfo.ProductId)
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	local key = tostring(receiptInfo.PurchaseId)
	local ok, alreadyProcessed = pcall(function()
		return receiptStore:UpdateAsync(key, function(old)
			if old == true then return true end
			return true
		end)
	end)
	if not ok then return Enum.ProductPurchaseDecision.NotProcessedYet end

	-- UpdateAsync above reserves an idempotency key. Donor total update uses
	-- a second receipt marker so retries cannot add the same donation twice.
	local grantOk, grantResult = pcall(function()
		return receiptStore:UpdateAsync("donor_" .. key, function(old)
			if old == true then return true end
			local current = donorStore:GetAsync(tostring(receiptInfo.PlayerId)) or 0
			donorStore:SetAsync(tostring(receiptInfo.PlayerId), current + amount)
			return true
		end)
	end)
	if not grantOk then
		-- Do not acknowledge receipt if donor accounting failed.
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	return Enum.ProductPurchaseDecision.PurchaseGranted
end

function ReceiptService.Init()
	MarketplaceService.ProcessReceipt = processReceipt
end

return ReceiptService
