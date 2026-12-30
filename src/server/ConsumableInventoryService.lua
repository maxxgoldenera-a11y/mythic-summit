--!strict
-- Session-fenced, idempotent inventory grants for repeatable consumable products.
-- A receipt ID and its balance increment are committed in the same UpdateAsync key.
local HttpService = game:GetService("HttpService")
local DataStoreService = require(script.Parent.LocalTestDataStores)
local Config = require(script.Parent.Config)
local Session = require(script.Parent.ProfileSessionCoordinator)

local Inventory = {}
local store = DataStoreService:GetDataStore(Config.DataStores.ConsumableInventory)
local MAX_RECORD_BYTES = 3_500_000
local ALLOWED_ITEMS = {
	revive = true,
	trail_hint = true,
}

type InventoryRecord = {
	SchemaVersion: number,
	SessionGeneration: number,
	Balances: {[string]: number},
	Receipts: {[string]: {ProductId: number, ItemId: string}},
	UseReceipts: {[string]: string},
	UseReceiptTimes: {[string]: number},
	PendingEffects: {[string]: {ItemId: string, CreatedAt: number, MysteryId: string?}},
}

local function validReceipt(receipt: any): boolean
	return typeof(receipt) == "table"
		and typeof(receipt.PurchaseId) == "string"
		and #receipt.PurchaseId > 0
		and #receipt.PurchaseId <= 48
		and typeof(receipt.ProductId) == "number"
		and receipt.ProductId == receipt.ProductId
		and receipt.ProductId > 0 and receipt.ProductId < math.huge
		and receipt.ProductId <= 2_147_483_647
		and receipt.ProductId == math.floor(receipt.ProductId)
		and typeof(receipt.PlayerId) == "number"
		and receipt.PlayerId == receipt.PlayerId
		and receipt.PlayerId > 0 and receipt.PlayerId < math.huge
		and receipt.PlayerId == math.floor(receipt.PlayerId)
end

local function isFiniteInteger(value: any, minimum: number, maximum: number): boolean
	return typeof(value) == "number" and value == value
		and value > -math.huge and value < math.huge
		and value == math.floor(value) and value >= minimum and value <= maximum
end

local function sanitize(raw: any, generation: number): InventoryRecord?
	if typeof(raw) ~= "table" or raw.SchemaVersion ~= 1
		or raw.SessionGeneration ~= generation
		or typeof(raw.Balances) ~= "table"
		or typeof(raw.Receipts) ~= "table" then
		return nil
	end
	-- Bound validation work and reject malformed/oversized records before copying
	-- their nested maps. Normal writes also enforce this limit before commit.
	local encodedOk, encoded = pcall(function() return HttpService:JSONEncode(raw) end)
	if not encodedOk or typeof(encoded) ~= "string" or #encoded > MAX_RECORD_BYTES then
		return nil
	end
	local result: InventoryRecord = {
		SchemaVersion = 1,
		SessionGeneration = generation,
		Balances = {},
		Receipts = {},
		UseReceipts = {},
		UseReceiptTimes = {},
		PendingEffects = {},
	}
	for itemId, count in raw.Balances do
		if typeof(itemId) ~= "string" or not ALLOWED_ITEMS[itemId]
			or not isFiniteInteger(count, 0, 2_147_483_647) then
			return nil
		end
		result.Balances[itemId] = count
	end
	for purchaseId, itemId in raw.Receipts do
		if typeof(purchaseId) ~= "string" or #purchaseId < 1 or #purchaseId > 48
			or typeof(itemId) ~= "table"
			or not isFiniteInteger(itemId.ProductId, 1, 2_147_483_647)
			or typeof(itemId.ItemId) ~= "string" or not ALLOWED_ITEMS[itemId.ItemId] then
			return nil
		end
		result.Receipts[purchaseId] = {ProductId = itemId.ProductId, ItemId = itemId.ItemId}
	end
	-- Added compatibly: existing schema-v1 inventories without this field remain readable.
	if raw.UseReceipts ~= nil then
		if typeof(raw.UseReceipts) ~= "table" then return nil end
		for useId, itemId in raw.UseReceipts do
			if typeof(useId) ~= "string" or #useId < 1 or #useId > 64
				or typeof(itemId) ~= "string" or not ALLOWED_ITEMS[itemId] then return nil end
			result.UseReceipts[useId] = itemId
		end
	end
	-- Optional compatible timestamp index lets completed server-side spend IDs
	-- expire after a bounded retry window. Zero means the effect is still pending.
	if raw.UseReceiptTimes ~= nil then
		if typeof(raw.UseReceiptTimes) ~= "table" then return nil end
		for useId, completedAt in raw.UseReceiptTimes do
			if typeof(useId) ~= "string" or result.UseReceipts[useId] == nil
				or not isFiniteInteger(completedAt, 0, 4_102_444_800) then return nil end
			result.UseReceiptTimes[useId] = completedAt
		end
	end
	-- Pending effects are durable recovery intents. Existing schema-v1 records
	-- without this field remain readable and are upgraded on their next write.
	if raw.PendingEffects ~= nil then
		if typeof(raw.PendingEffects) ~= "table" then return nil end
		for useId, effect in raw.PendingEffects do
			if typeof(useId) ~= "string" or #useId < 1 or #useId > 64
				or typeof(effect) ~= "table" or not ALLOWED_ITEMS[effect.ItemId]
				or not isFiniteInteger(effect.CreatedAt, 0, 4_102_444_800) then return nil end
			local mysteryId: string? = nil
			if effect.MysteryId ~= nil then
				if typeof(effect.MysteryId) ~= "string" or #effect.MysteryId < 1 or #effect.MysteryId > 64 then return nil end
				mysteryId = effect.MysteryId
			end
			if result.UseReceipts[useId] ~= effect.ItemId then return nil end
			result.PendingEffects[useId] = {ItemId = effect.ItemId, CreatedAt = effect.CreatedAt, MysteryId = mysteryId}
		end
	end
	return result
end

function Inventory.Grant(player: Player, receipt: any, itemId: string): boolean
	if not ALLOWED_ITEMS[itemId] or not validReceipt(receipt)
		or receipt.PlayerId ~= player.UserId or not Session.IsReady(player) then
		return false
	end
	local generation = Session.GetGeneration(player)
	if not generation then return false end
	local key = tostring(player.UserId)
	local rejection: string? = nil
	local ok, result = pcall(function()
		return store:UpdateAsync(key, function(raw)
			if not Session.IsReady(player) or Session.GetGeneration(player) ~= generation then
				rejection = "session generation changed"
				return nil
			end
			local record: InventoryRecord
			if raw == nil then
				record = {SchemaVersion = 1, SessionGeneration = generation, Balances = {}, Receipts = {}, UseReceipts = {}, UseReceiptTimes = {}, PendingEffects = {}}
			else
				local clean = sanitize(raw, generation)
				if not clean then
					rejection = "inventory schema or generation mismatch"
					return nil
				end
				record = clean
			end

			local previousItem = record.Receipts[receipt.PurchaseId]
			if previousItem ~= nil then
				if previousItem.ItemId ~= itemId or previousItem.ProductId ~= receipt.ProductId then
					rejection = "PurchaseId already belongs to another product family item"
					return nil
				end
				return record
			end

			record.Receipts[receipt.PurchaseId] = {ProductId = receipt.ProductId, ItemId = itemId}
			record.Balances[itemId] = (record.Balances[itemId] or 0) + 1
			local encodedOk, encoded = pcall(function() return HttpService:JSONEncode(record) end)
			if not encodedOk or typeof(encoded) ~= "string" or #encoded > MAX_RECORD_BYTES then
				rejection = "inventory safety size limit reached"
				return nil
			end
			return record
		end)
	end)
	if not ok or typeof(result) ~= "table" then
		warn("MYTHIC SUMMIT: consumable grant failed", player.UserId, receipt.PurchaseId, rejection or result)
		return false
	end
	local saved = sanitize(result, generation)
	if not saved or saved.Receipts[receipt.PurchaseId] == nil
		or saved.Receipts[receipt.PurchaseId].ItemId ~= itemId
		or saved.Receipts[receipt.PurchaseId].ProductId ~= receipt.ProductId then return false end
	if not Session.IsReady(player) or Session.GetGeneration(player) ~= generation then return false end
	player:SetAttribute("Consumable_" .. itemId, saved.Balances[itemId] or 0)
	return true
end

-- Remove a purchase marker only after the global receipt ledger durably records
-- completion. Completed receipts are checked in that global ledger before any
-- inventory grant, so retaining every historical PurchaseId in this profile is
-- unnecessary. If this cleanup fails, the extra marker is harmless and retriable.
function Inventory.AcknowledgeReceipt(player: Player, receipt: any): boolean
	if not validReceipt(receipt) or receipt.PlayerId ~= player.UserId or not Session.IsReady(player) then return false end
	local generation = Session.GetGeneration(player)
	if not generation then return false end
	local rejection: string? = nil
	local ok, result = pcall(function()
		return store:UpdateAsync(tostring(player.UserId), function(raw)
			if not Session.IsReady(player) or Session.GetGeneration(player) ~= generation then
				rejection = "session generation changed"
				return nil
			end
			local record = sanitize(raw, generation)
			if not record then rejection = "inventory unavailable or schema mismatch"; return nil end
			local prior = record.Receipts[receipt.PurchaseId]
			if prior == nil then return record end
			if prior.ProductId ~= receipt.ProductId then
				rejection = "receipt identity conflict during acknowledgement"
				return nil
			end
			record.Receipts[receipt.PurchaseId] = nil
			return record
		end)
	end)
	if not ok or typeof(result) ~= "table" then
		warn("MYTHIC SUMMIT: consumable receipt marker cleanup failed", player.UserId, receipt.PurchaseId, rejection or result)
		return false
	end
	local saved = sanitize(result, generation)
	return saved ~= nil and saved.Receipts[receipt.PurchaseId] == nil
		and Session.IsReady(player) and Session.GetGeneration(player) == generation
end

-- Consume one item atomically. Concurrent requests cannot drive a balance below zero.
-- A failed/ambiguous DataStore operation returns false; callers must not grant the effect.
function Inventory.Consume(player: Player, itemId: string, useId: string, effectMetadata: any?): (boolean, boolean)
	-- Returns (success, newlyConsumed). A replay is successful but must not reapply its effect.
	if not ALLOWED_ITEMS[itemId] or typeof(useId) ~= "string" or #useId < 1 or #useId > 64
		or not Session.IsReady(player) then return false, false end
	local mysteryId: string? = nil
	if effectMetadata ~= nil then
		if itemId ~= "trail_hint" or typeof(effectMetadata) ~= "table"
			or typeof(effectMetadata.MysteryId) ~= "string" or #effectMetadata.MysteryId < 1
			or #effectMetadata.MysteryId > 64 then return false, false end
		mysteryId = effectMetadata.MysteryId
	end
	local generation = Session.GetGeneration(player)
	if not generation then return false, false end
	local didConsumeOrAlreadyConsume = false
	local didConsumeNew = false
	local rejection: string? = nil
	local ok, result = pcall(function()
		return store:UpdateAsync(tostring(player.UserId), function(raw)
			didConsumeOrAlreadyConsume = false
			didConsumeNew = false
			if not Session.IsReady(player) or Session.GetGeneration(player) ~= generation then
				rejection = "session generation changed"
				return nil
			end
			local record = sanitize(raw, generation)
			if not record then
				rejection = "inventory unavailable or schema mismatch"
				return nil
			end
			-- Retain completed spend IDs for 30 days, which covers the retry/recovery
			-- window while preventing an ever-growing per-player use journal. Pending
			-- effects (timestamp zero) are never pruned.
			local now = os.time()
			for oldUseId, completedAt in record.UseReceiptTimes do
				if completedAt > 0 and now - completedAt > 30 * 24 * 60 * 60
					and record.PendingEffects[oldUseId] == nil then
					record.UseReceiptTimes[oldUseId] = nil
					record.UseReceipts[oldUseId] = nil
				end
			end
			local previousUse = record.UseReceipts[useId]
			if previousUse ~= nil then
				if previousUse ~= itemId then
					rejection = "use request ID belongs to another item"
					return nil
				end
				didConsumeOrAlreadyConsume = true
				didConsumeNew = false
				return record
			end
			local balance = record.Balances[itemId] or 0
			if balance < 1 then
				rejection = "insufficient inventory"
				return record
			end
			record.Balances[itemId] = balance - 1
			record.UseReceipts[useId] = itemId
			record.UseReceiptTimes[useId] = 0
			record.PendingEffects[useId] = {ItemId = itemId, CreatedAt = now, MysteryId = mysteryId}
			local encodedOk, encoded = pcall(function() return HttpService:JSONEncode(record) end)
			if not encodedOk or typeof(encoded) ~= "string" or #encoded > MAX_RECORD_BYTES then
				rejection = "inventory safety size limit reached"
				return nil
			end
			didConsumeOrAlreadyConsume = true
			didConsumeNew = true
			return record
		end)
	end)
	if not ok or typeof(result) ~= "table" then
		warn("MYTHIC SUMMIT: consumable use failed", player.UserId, itemId, rejection or result)
		return false, false
	end
	local saved = sanitize(result, generation)
	if not saved or not didConsumeOrAlreadyConsume or saved.UseReceipts[useId] ~= itemId
		or not Session.IsReady(player) or Session.GetGeneration(player) ~= generation then
		return false, false
	end
	player:SetAttribute("Consumable_" .. itemId, saved.Balances[itemId] or 0)
	return true, didConsumeNew
end


-- Return durable effects that were consumed but not yet acknowledged as applied.
-- Callers must apply each effect idempotently, then call CompleteEffect.
function Inventory.GetPendingEffects(player: Player): {{UseId: string, ItemId: string, CreatedAt: number, MysteryId: string?}}?
	if not Session.IsReady(player) then return nil end
	local generation = Session.GetGeneration(player)
	if not generation then return nil end
	local ok, raw = pcall(function() return store:GetAsync(tostring(player.UserId)) end)
	if not ok or not Session.IsReady(player) or Session.GetGeneration(player) ~= generation then return nil end
	local record = sanitize(raw, generation)
	if not record then return nil end
	local pending = {}
	for useId, effect in record.PendingEffects do
		table.insert(pending, {UseId = useId, ItemId = effect.ItemId, CreatedAt = effect.CreatedAt, MysteryId = effect.MysteryId})
	end
	table.sort(pending, function(a, b) return a.CreatedAt < b.CreatedAt end)
	return pending
end

-- Acknowledge a pending effect only after its idempotent gameplay action is applied.
function Inventory.CompleteEffect(player: Player, itemId: string, useId: string): boolean
	if not ALLOWED_ITEMS[itemId] or typeof(useId) ~= "string" or #useId < 1 or #useId > 64
		or not Session.IsReady(player) then return false end
	local generation = Session.GetGeneration(player)
	if not generation then return false end
	local rejection: string? = nil
	local ok, result = pcall(function()
		return store:UpdateAsync(tostring(player.UserId), function(raw)
			if not Session.IsReady(player) or Session.GetGeneration(player) ~= generation then
				rejection = "session generation changed"
				return nil
			end
			local record = sanitize(raw, generation)
			if not record or record.UseReceipts[useId] ~= itemId then
				rejection = "use receipt missing or item mismatch"
				return nil
			end
			local pending = record.PendingEffects[useId]
			if pending and pending.ItemId ~= itemId then
				rejection = "pending effect item mismatch"
				return nil
			end
			if pending then
				record.PendingEffects[useId] = nil
				record.UseReceiptTimes[useId] = os.time()
			end
			return record
		end)
	end)
	if not ok or typeof(result) ~= "table" then
		warn("MYTHIC SUMMIT: consumable effect completion failed", player.UserId, useId, rejection or result)
		return false
	end
	local saved = sanitize(result, generation)
	return saved ~= nil and saved.UseReceipts[useId] == itemId
		and saved.PendingEffects[useId] == nil
		and Session.IsReady(player) and Session.GetGeneration(player) == generation
end

function Inventory.GetBalance(player: Player, itemId: string): number?
	if not ALLOWED_ITEMS[itemId] or not Session.IsReady(player) then return nil end
	local generation = Session.GetGeneration(player)
	if not generation then return nil end
	local ok, raw = pcall(function() return store:GetAsync(tostring(player.UserId)) end)
	if not ok then return nil end
	if not Session.IsReady(player) or Session.GetGeneration(player) ~= generation then return nil end
	local record = sanitize(raw, generation)
	if not record then return nil end
	return record.Balances[itemId] or 0
end

function Inventory.Init()
	local Players = game:GetService("Players")
	local function publish(player: Player)
		if not Session.WaitForReady(player) then return end
		for itemId in ALLOWED_ITEMS do
			local count = Inventory.GetBalance(player, itemId)
			if count ~= nil and Session.IsReady(player) then
				player:SetAttribute("Consumable_" .. itemId, count)
			end
		end
	end
	Players.PlayerAdded:Connect(function(player) task.spawn(publish, player) end)
	for _, player in Players:GetPlayers() do task.spawn(publish, player) end
end

return Inventory
