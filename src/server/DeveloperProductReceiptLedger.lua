--!strict
-- Durable, idempotent completion ledger for non-donation Developer Products.
-- Call MarkCompleted only AFTER the product family's grant is durably committed.
local DataStoreService = require(script.Parent.LocalTestDataStores)
local Config = require(script.Parent.Config)

local Ledger = {}
local store = DataStoreService:GetDataStore(Config.DataStores.DeveloperProductReceipts)

export type ReceiptStatus = "Completed" | "Pending" | "Unavailable" | "Conflict"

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

local function matches(record: any, receiptInfo: any): boolean
	return typeof(record) == "table"
		and record.Status == "Completed"
		and record.PurchaseId == receiptInfo.PurchaseId
		and record.ProductId == receiptInfo.ProductId
		and record.PlayerId == receiptInfo.PlayerId
end

function Ledger.GetStatus(receiptInfo: any): ReceiptStatus
	if not validReceipt(receiptInfo) then return "Conflict" end
	local ok, result = pcall(function()
		return store:GetAsync("p_" .. receiptInfo.PurchaseId)
	end)
	if not ok then
		warn("MYTHIC SUMMIT: Developer Product receipt lookup unavailable", receiptInfo.PurchaseId, result)
		return "Unavailable"
	end
	if result == nil then return "Pending" end
	if matches(result, receiptInfo) then return "Completed" end
	-- A record for the same PurchaseId with different identity/schema must never
	-- be treated as a fresh receipt.
	return "Conflict"
end

function Ledger.MarkCompleted(receiptInfo: any): boolean
	if not validReceipt(receiptInfo) then return false end
	local key = "p_" .. receiptInfo.PurchaseId
	local ok, result = pcall(function()
		return store:UpdateAsync(key, function(raw)
			if raw ~= nil then
				if matches(raw, receiptInfo) then return raw end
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
	return matches(result, receiptInfo)
end

return Ledger
