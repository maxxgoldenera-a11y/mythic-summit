--!nonstrict
-- Unpublished Studio files cannot access Roblox DataStores.
-- This adapter is session-local and never persists data to Roblox.
local RunService = game:GetService("RunService")
if not RunService:IsStudio() or game.PlaceId ~= 0 or game.GameId ~= 0 then
	return game:GetService("DataStoreService")
end

local stores = {}
local function copy(value)
	if type(value) ~= "table" then return value end
	local result = {}
	for key, item in pairs(value) do result[key] = copy(item) end
	return result
end

local function getStore(name, ordered)
	local key = (ordered and "ordered:" or "standard:") .. name
	if stores[key] then return stores[key] end
	local values = {}
	local store = {}
	function store:GetAsync(id, _options)
		return copy(values[id])
	end
	function store:UpdateAsync(id, transform)
		local updated = transform(copy(values[id]))
		if updated ~= nil then values[id] = copy(updated) end
		return copy(updated)
	end
	function store:GetSortedAsync(ascending, pageSize)
		local rows = {}
		for id, value in pairs(values) do
			if type(value) == "number" then table.insert(rows, {key = id, value = value}) end
		end
		table.sort(rows, function(a, b)
			if a.value == b.value then return tostring(a.key) < tostring(b.key) end
			if ascending then return a.value < b.value end
			return a.value > b.value
		end)
		while #rows > pageSize do table.remove(rows) end
		return {GetCurrentPage = function() return copy(rows) end}
	end
	stores[key] = store
	return store
end
return {
	GetDataStore = function(_, name) return getStore(name, false) end,
	GetOrderedDataStore = function(_, name) return getStore(name, true) end,
}
