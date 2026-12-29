--!strict
-- The single Developer Product receipt entry point for this experience.
-- Product families register their own idempotent handlers before Init().
local MarketplaceService = game:GetService("MarketplaceService")

local Router = {}

type ReceiptHandler = (receiptInfo: any) -> Enum.ProductPurchaseDecision
local handlers: {[number]: ReceiptHandler} = {}
local invalidProducts: {[number]: boolean} = {}
local initialized = false

local function isPositiveInteger(value: any): boolean
	return typeof(value) == "number"
		and value > 0
		and value < math.huge
		and value == math.floor(value)
end

function Router.RegisterProduct(productId: number, handler: ReceiptHandler): boolean
	if initialized then
		warn("MYTHIC SUMMIT: receipt product registration rejected after router initialization", productId)
		return false
	end
	if not isPositiveInteger(productId) or typeof(handler) ~= "function" then
		warn("MYTHIC SUMMIT: invalid Developer Product handler registration")
		return false
	end
	if invalidProducts[productId] then return false end
	if handlers[productId] ~= nil then
		-- A product ID shared by two reward families is ambiguous. Disable that
		-- ID entirely rather than silently letting the first registered handler win.
		handlers[productId] = nil
		invalidProducts[productId] = true
		warn("MYTHIC SUMMIT: conflicting Developer Product ID disabled", productId)
		return false
	end
	handlers[productId] = handler
	return true
end

local function processReceipt(receiptInfo: any): Enum.ProductPurchaseDecision
	if typeof(receiptInfo) ~= "table"
		or not isPositiveInteger(receiptInfo.ProductId)
		or not isPositiveInteger(receiptInfo.PlayerId)
		or typeof(receiptInfo.PurchaseId) ~= "string"
		or receiptInfo.PurchaseId == ""
		or #receiptInfo.PurchaseId > 128 then
		warn("MYTHIC SUMMIT: malformed Developer Product receipt at router")
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	if invalidProducts[receiptInfo.ProductId] then
		warn("MYTHIC SUMMIT: conflicting Developer Product ID is disabled", receiptInfo.ProductId)
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local handler = handlers[receiptInfo.ProductId]
	if not handler then
		-- Fail closed: never acknowledge an unconfigured product.
		warn("MYTHIC SUMMIT: no receipt handler registered for Developer Product", receiptInfo.ProductId)
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	local ok, decision = pcall(handler, receiptInfo)
	if not ok then
		warn("MYTHIC SUMMIT: Developer Product handler raised an error", receiptInfo.ProductId, decision)
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	if decision ~= Enum.ProductPurchaseDecision.PurchaseGranted
		and decision ~= Enum.ProductPurchaseDecision.NotProcessedYet then
		warn("MYTHIC SUMMIT: Developer Product handler returned an invalid decision", receiptInfo.ProductId)
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	return decision
end

function Router.Init()
	if initialized then
		warn("MYTHIC SUMMIT: Developer Product receipt router initialized more than once")
		return
	end
	initialized = true
	-- This is the only MarketplaceService.ProcessReceipt assignment in the project.
	MarketplaceService.ProcessReceipt = processReceipt
end

return Router
