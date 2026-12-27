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
		or receiptInfo.PlayerId ~= math.floor(receiptInfo.PlayerId)
		or typeof(receiptInfo.ProductId) ~= "number"
		or receiptInfo.ProductId <= 0
		or receiptInfo.ProductId ~= math.floor(receiptInfo.ProductId)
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
			-- The session generation fences this receipt attempt, not the durable
			-- purchase history. A player's receipt ledger must survive every rejoin.
			if not Session.IsReady(player) or Session.GetGeneration(player) ~= generation then
				rejectionReason = "profile session changed during receipt update"
				return nil
			end

			local oldRecord = if typeof(old) == "table" then old else {}
			local oldReceipts = if typeof(oldRecord.Receipts) == "table" then oldRecord.Receipts else {}
			if oldReceipts[purchaseId] == true then
				-- A duplicate delivery is already durable; return the ledger so the
				-- OrderedDataStore projection can be retried without adding the amount.
				return oldRecord
			end

			-- Never mutate the value passed into UpdateAsync; Roblox may rerun
			-- this callback after a concurrent write. A missing key is a valid
			-- first purchase and starts with an empty receipt set and zero total.
			local updated = table.clone(oldRecord)
			local receipts = copyReceiptMap(oldReceipts)
			receipts[purchaseId] = true
			updated.Receipts = receipts
			updated.Total = math.max(0, math.floor(tonumber(oldRecord.Total) or 0)) + amount
			updated.SchemaVersion = 1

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

	if not ok or typeof(ledger) ~= "table" or typeof(ledger.Total) ~= "number" then
		warn("MYTHIC SUMMIT: donation ledger update failed", receiptInfo.PlayerId, rejectionReason or ledger)
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	-- A receipt can commit just as a player leaves. Do not project or grant it
	-- from an obsolete server session; Roblox will retry and the duplicate path
	-- will safely rebuild the ranking projection on the next delivery.
	if not Session.IsReady(player) or Session.GetGeneration(player) ~= generation then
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
