--!strict
-- Developer Product receipts: grant only server-configured products.
-- A deterministic sharded ledger stores PurchaseIds; a small index aggregates
-- shard subtotals. Every receipt shard fails closed below Roblox's per-key limit.
local Players = game:GetService("Players")
local DataStoreService = require(script.Parent.LocalTestDataStores)
local HttpService = game:GetService("HttpService")

local Config = require(script.Parent.Config)
local Session = require(script.Parent.ProfileSessionCoordinator)

local ReceiptService = {}
local donorLedger = DataStoreService:GetDataStore(Config.DataStores.DonationReceipts)
local donorRankings = DataStoreService:GetOrderedDataStore(Config.DataStores.DonorTotals)

-- Persisted schema constants. Changing the count or hash requires a new schema version.
local RECEIPT_SHARD_COUNT = 16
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

local function isPositiveInteger(value: any): boolean
	return typeof(value) == "number"
		and value > 0
		and value < math.huge
		and value == math.floor(value)
end

local function processReceipt(receiptInfo)
	if typeof(receiptInfo) ~= "table"
		or not isPositiveInteger(receiptInfo.PlayerId)
		or not isPositiveInteger(receiptInfo.ProductId)
		or typeof(receiptInfo.PurchaseId) ~= "string"
		or receiptInfo.PurchaseId == ""
		or #receiptInfo.PurchaseId > 128 then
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
		or not isPositiveInteger(receiptInfo.CurrencySpent) then
		warn("MYTHIC SUMMIT: invalid donation currency or amount", receiptInfo.ProductId)
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local amount = receiptInfo.CurrencySpent
	local purchaseId = receiptInfo.PurchaseId

	-- PurchaseId hashing is deterministic across servers and retries.
	-- The shard count and algorithm are persisted schema and must not change in place.
	local hash = 0
	for index = 1, #purchaseId do
		hash = (hash * 31 + string.byte(purchaseId, index)) % RECEIPT_SHARD_COUNT
	end
	local shardNumber = hash + 1
	local shardKey = tostring(shardNumber)
	local userPrefix = "user_" .. tostring(receiptInfo.PlayerId) .. "_r2_"
	local receiptKey = userPrefix .. "s" .. shardKey
	local indexKey = userPrefix .. "index"
	local rejectionReason: string? = nil

	-- First commit: atomically deduplicate this PurchaseId and update its shard subtotal.
	local shardOk, shard = pcall(function()
		return donorLedger:UpdateAsync(receiptKey, function(old)
			if not Session.IsReady(player) or Session.GetGeneration(player) ~= generation then
				rejectionReason = "profile session changed during receipt shard update"
				return nil
			end

			if old ~= nil and typeof(old) ~= "table" then
				rejectionReason = "receipt shard has an invalid stored type"
				return nil
			end
			local oldRecord = if typeof(old) == "table" then old else {}
			if old ~= nil and oldRecord.SessionGeneration ~= generation then
				rejectionReason = "receipt shard session generation mismatch"
				return nil
			end
			if old ~= nil and oldRecord.SchemaVersion == nil then
				-- ProfileSessionCoordinator creates a generation-only empty record
				-- when fencing a shard before its first donation.
				if oldRecord.Receipts ~= nil or oldRecord.Total ~= nil then
					rejectionReason = "empty receipt shard contains unexpected data"
					return nil
				end
			elseif old ~= nil and (
				oldRecord.SchemaVersion ~= 2
				or typeof(oldRecord.Total) ~= "number"
				or oldRecord.Total < 0
				or oldRecord.Total >= math.huge
				or oldRecord.Total ~= math.floor(oldRecord.Total)
				or typeof(oldRecord.Receipts) ~= "table"
			) then
				rejectionReason = "receipt shard schema is invalid"
				return nil
			end
			local oldReceipts = if typeof(oldRecord.Receipts) == "table" then oldRecord.Receipts else {}
			local receipts = copyReceiptMap(oldReceipts)
			if receipts[purchaseId] == true then
				-- Normalize to the v2 schema while preserving the committed total.
				return {
					Receipts = receipts,
					Total = math.floor(tonumber(oldRecord.Total) or 0),
					SchemaVersion = 2,
					SessionGeneration = generation,
				}
			end

			receipts[purchaseId] = true
			local updated = {
				Receipts = receipts,
				Total = math.max(0, math.floor(tonumber(oldRecord.Total) or 0)) + amount,
				SchemaVersion = 2,
				SessionGeneration = generation,
			}

			local encodedOk, serialized = pcall(function()
				return HttpService:JSONEncode(updated)
			end)
			if not encodedOk or typeof(serialized) ~= "string" or #serialized > MAX_LEDGER_BYTES then
				rejectionReason = "receipt shard safety size limit reached"
				return nil
			end
			return updated
		end)
	end)

	if not shardOk
		or typeof(shard) ~= "table"
		or typeof(shard.Total) ~= "number"
		or shard.Total < 0
		or shard.Total >= math.huge
		or shard.Total ~= math.floor(shard.Total) then
		warn("MYTHIC SUMMIT: donation receipt shard update failed", receiptInfo.PlayerId, rejectionReason or shard)
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	if not Session.IsReady(player) or Session.GetGeneration(player) ~= generation then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	-- Second commit: monotonically project this shard's subtotal into a small
	-- fixed-size index. max() makes retries idempotent and concurrent shard
	-- updates merge without losing one another.
	local indexOk, aggregate = pcall(function()
		return donorLedger:UpdateAsync(indexKey, function(old)
			if not Session.IsReady(player) or Session.GetGeneration(player) ~= generation then
				rejectionReason = "profile session changed during receipt index update"
				return nil
			end

			if old ~= nil and typeof(old) ~= "table" then
				rejectionReason = "receipt aggregate index has an invalid stored type"
				return nil
			end
			local oldIndex = if typeof(old) == "table" then old else {}
			if old ~= nil and oldIndex.SessionGeneration ~= generation then
				rejectionReason = "receipt aggregate index session generation mismatch"
				return nil
			end
			-- ProfileSessionCoordinator fences this key before receipts are enabled.
			-- Its first-write record contains only SessionGeneration, so accept that
			-- empty shape and initialize the fixed v2 index below.
			if old ~= nil and oldIndex.SchemaVersion == nil then
				if oldIndex.ShardTotals ~= nil then
					rejectionReason = "empty receipt aggregate index contains unexpected data"
					return nil
				end
			elseif old ~= nil and (
				oldIndex.SchemaVersion ~= 2 or typeof(oldIndex.ShardTotals) ~= "table"
			) then
				rejectionReason = "receipt aggregate index schema is invalid"
				return nil
			end
			local oldTotals = if typeof(oldIndex.ShardTotals) == "table" then oldIndex.ShardTotals else {}
			-- Rebuild only the fixed shard slots so the index cannot grow with
			-- unknown fields or an obsolete schema payload.
			local totals: {[string]: number} = {}
			for shardIndex = 1, RECEIPT_SHARD_COUNT do
				local slot = tostring(shardIndex)
				local previous = tonumber(oldTotals[slot]) or 0
				if previous < 0 or previous >= math.huge or previous ~= math.floor(previous) then
					rejectionReason = "receipt aggregate index contains an invalid subtotal"
					return nil
				end
				totals[slot] = previous
			end
			totals[shardKey] = math.max(
				totals[shardKey],
				math.floor(tonumber(shard.Total) or 0)
			)
			return {
				ShardTotals = totals,
				SchemaVersion = 2,
				SessionGeneration = generation,
			}
		end)
	end)

	if not indexOk or typeof(aggregate) ~= "table" or typeof(aggregate.ShardTotals) ~= "table" then
		warn("MYTHIC SUMMIT: donation aggregate index update failed", receiptInfo.PlayerId, rejectionReason or aggregate)
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	if not Session.IsReady(player) or Session.GetGeneration(player) ~= generation then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	local lifetimeTotal = 0
	for shardIndex = 1, RECEIPT_SHARD_COUNT do
		local subtotal = tonumber(aggregate.ShardTotals[tostring(shardIndex)]) or 0
		if subtotal < 0 or subtotal >= math.huge then
			warn("MYTHIC SUMMIT: invalid donor aggregate subtotal", receiptInfo.PlayerId, shardIndex)
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		lifetimeTotal += math.floor(subtotal)
	end

	local rankOk, rankErr = pcall(function()
		donorRankings:UpdateAsync(tostring(receiptInfo.PlayerId), function(old)
			return math.max(0, math.floor(tonumber(old) or 0), lifetimeTotal)
		end)
	end)
	if not rankOk then
		warn("MYTHIC SUMMIT: donor ranking update failed", receiptInfo.PlayerId, rankErr)
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	-- All durable receipt, aggregate, and ranking commits are complete. If the
	-- player session changed during the final projection, resolve the receipt
	-- without publishing an attribute into the stale server's local Player.
	if Session.IsReady(player) and Session.GetGeneration(player) == generation then
		player:SetAttribute("LifetimeDonatedRobux", lifetimeTotal)
	end
	return Enum.ProductPurchaseDecision.PurchaseGranted
end

function ReceiptService.RegisterWithRouter(router: any)
	-- Donation products use the same global receipt entry point as every other
	-- Developer Product, while retaining this service's isolated donor ledger.
	for productId, enabled in Config.DonationProducts do
		if enabled == true then
			if not router.RegisterProduct(productId, processReceipt) then
				warn("MYTHIC SUMMIT: failed to register donation receipt product", productId)
			end
		end
	end
end

return ReceiptService
