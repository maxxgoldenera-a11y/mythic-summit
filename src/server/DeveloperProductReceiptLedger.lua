--!strict
-- Durable, idempotent completion ledger for non-donation Developer Products.
-- Call only AFTER the product family's grant has been durably committed.
local DataStoreService = game:GetService("DataStoreService")
local Config = require(script.Parent.Config)

local Ledger = {}
local store = DataStoreService:GetDataStore(Config.DataStores.DeveloperProductReceipts)

local function validReceipt(receiptInfo: any): boolean
	return typeof(receiptInfo) == "table"
		and typeof(receiptInfo.PurchaseId) == "string"
		and #receiptInfo.PurchaseId > 0
		and #receiptInfo.PurchaseId <= 48
		and typeof(receiptInfo.ProductId) == "number"
		and receiptInfo.ProductId > 0
		and receiptInfo.ProductId == math.floor(receiptInfo.ProductId)
		and typeof(receiptInfo.PlayerId) == "number"
		and receiptInfo.PlayerId > 0
		and receiptInfo.PlayerId == math.floor(receiptInfo.PlayerId)
end

function Ledger.IsCompleted(receiptInfo: any): boolean
	if not validReceipt(receiptInfo) then return false end
	local ok, result = pcall(function()
		return store:GetAsync("p_" .. receiptInfo.PurchaseId)
	end)
	if not ok then
		warn("MYTHIC SUMMIT: Developer Product receipt lookup failed", receiptInfo.PurchaseId, result)
		return false
	end
	return typeof(result) == "table"
		and result.Status == "Completed"
		and result.PurchaseId == receiptInfo.PurchaseId
		and result.ProductId == receiptInfo.ProductId
		and result.PlayerId == receiptInfo.PlayerId
end

function Ledger.MarkCompleted(receiptInfo: any): boolean
	if not validReceipt(receiptInfo) then return false end
	local key = "p_" .. receiptInfo.PurchaseId
	local ok, result = pcall(function()
		return store:UpdateAsync(key, function(raw)
			if typeof(raw) == "table" then
				-- A matching completion is idempotent; a mismatched identity fails closed.
				if raw.Status == "Completed"
					and raw.PurchaseId == receiptInfo.PurchaseId
					and raw.ProductId == receiptInfo.ProductId
					and raw.PlayerId == receiptInfo.PlayerId then
					return raw
				end
				return nil
			end
			return {
				Status = "Completed",
				PurchaseId = receiptInfo.PurchaseId,
				ProductId = receiptInfo.ProductId,
				PlayerId = receiptInfo.PlayerId,
				CompletedAt = os.time(),
			}
		end)
	end)
	if not ok then
		warn("MYTHIC SUMMIT: Developer Product receipt completion write failed", receiptInfo.PurchaseId, result)
		return false
	end
	return typeof(result) == "table"
		and result.Status == "Completed"
		and result.PurchaseId == receiptInfo.PurchaseId
		and result.ProductId == receiptInfo.ProductId
		and result.PlayerId == receiptInfo.PlayerId
end

return Ledger
