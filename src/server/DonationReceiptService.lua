--!strict
-- Developer Product receipts: grant only server-configured products.
-- The per-user ledger keeps the PurchaseId and lifetime total in one atomic key.
-- A defensive size ceiling prevents a receipt history from exceeding Roblox's
-- 4 MiB per-key DataStore limit. Reaching the ceiling fails closed; it never
-- silently drops receipt IDs or grants a potentially duplicate donation.
local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")

local Config = require(script.Parent.Config)
local Session = require(script.Parent.ProfileSessionCoordinator)

local ReceiptService = {}
local donorLedger = DataStoreService:GetDataStore(Config.DataStores.DonationReceipts)
local donorRankings = DataStoreService:GetOrderedDataStore(Config.DataStores.DonorTotals)

local MAX_LEDGER_BYTES = 3_500_000

local function copyReceiptMap(source: {[string]: any}): {[string]: boolean}
	local copy: {[string]: boolean} = {}
	for purchaseId, granted in pairs(source) do
		if typeof(purchaseId) == "string" and granted == true then
			copy[purchaseId] = true
		end
	end
	return copy
end

local function processReceipt(receiptInfo)
	if typeof(receiptInfo) ~= "table"
		or typeof(receiptInfo.PlayerId) ~= "number"
		or receiptInfo.PlayerId <= 0
		or typeof(receiptInfo.ProductId) ~= "number"
		or typeof(receiptInfo.PurchaseId) ~= "string"
		or receiptInfo.PurchaseId == "" then
		warn("MYTHIC SUMMIT: malformed Developer Product receipt")
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	local player = Players:GetPlayerByUserId(receiptInfo.PlayerId)
	if not player or not Session.IsReady(player) then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local generation = Session.GetGeneration(player)
	if not generation then return Enum.ProductPurchaseDecision.NotProcessedYet end

	-- Product IDs are an explicit server-side allowlist. Use the receipt's
	-- actual spend rather than a configured sticker price so price optimization
	-- cannot make the donor total inaccurate.
	if Config.DonationProducts[receiptInfo.ProductId] ~= true then
		warn("MYTHIC SUMMIT: unconfigured donation product", receiptInfo.ProductId)
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	if receiptInfo.CurrencyType ~= Enum.CurrencyType.Robux
		or typeof(receiptInfo.CurrencySpent) ~= "number"
		or receiptInfo.CurrencySpent <= 0
		or receiptInfo.CurrencySpent ~= math.floor(receiptInfo.CurrencySpent) then
		warn("MYTHIC SUMMIT: invalid donation currency or amount", receiptInfo.ProductId)
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local amount = receiptInfo.CurrencySpent

	local key = "user_" .. tostring(receiptInfo.PlayerId)
	local purchaseId = receiptInfo.PurchaseId
	local rejectionReason: string? = nil
	local ok, ledger = pcall(function()
		return donorLedger:UpdateAsync(key, function(old)
			if not Session.IsReady(player) or Session.GetGeneration(player) ~= generation then return nil end
			if typeof(old) ~= "table" or old.SessionGeneration ~= generation then
				rejectionReason = "session generation mismatch"
				return nil
			end

			local oldReceipts = if typeof(old.Receipts) == "table" then old.Receipts else {}
			if oldReceipts[purchaseId] == true then
				-- The receipt was already counted. Return the current record unchanged.
				return old
			end

			-- Never mutate the value passed into UpdateAsync; Roblox may rerun
			-- this callback after a concurrent write.
			local updated = table.clone(old)
			local receipts = copyReceiptMap(oldReceipts)
			receipts[purchaseId] = true
			updated.Receipts = receipts
			updated.Total = math.max(0, math.floor(tonumber(old.Total) or 0)) + amount
			updated.SessionGeneration = generation

			local encodedOk, serialized = pcall(function()
				return HttpService:JSONEncode(updated)
			end)
			if not encodedOk or typeof(serialized) ~= "string" or #serialized > MAX_LEDGER_BYTES then
				rejectionReason = "receipt ledger safety size limit reached"
				return nil
			end
			return updated
		end)
	end)

	if not ok or typeof(ledger) ~= "table" or ledger.SessionGeneration ~= generation then
		warn("MYTHIC SUMMIT: donation ledger update failed", receiptInfo.PlayerId, rejectionReason or ledger)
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
