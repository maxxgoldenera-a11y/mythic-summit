--!strict
-- Bounded, server-written audit history for Creator-only administrative actions.
local DataStoreService = game:GetService("DataStoreService")

local CreatorConfig = require(script.Parent.CreatorConfig)
local CreatorAccessService = require(script.Parent.CreatorAccessService)

local CreatorAuditService = {}
local auditStore = DataStoreService:GetDataStore(CreatorConfig.AuditDataStore)
local AUDIT_KEY = "recent_actions"

export type AuditEntry = {
	id: string,
	actorUserId: number,
	action: string,
	targetUserId: number?,
	details: string,
	timestamp: number,
}

local function cleanDetails(details: string?): string
	if details == nil then
		return ""
	end
	return string.sub(details, 1, 240)
end

function CreatorAuditService.Record(
	actor: Player,
	action: string,
	targetUserId: number?,
	details: string?
): (boolean, string?)
	local authorized, reason = CreatorAccessService.RequireCreator(actor)
	if not authorized then
		return false, reason
	end

	if action == "" or #action > 64 then
		return false, "Invalid audit action."
	end
	if targetUserId ~= nil and targetUserId <= 0 then
		return false, "Invalid target UserId."
	end

	local entry: AuditEntry = {
		id = game:GetService("HttpService"):GenerateGUID(false),
		actorUserId = actor.UserId,
		action = action,
		targetUserId = targetUserId,
		details = cleanDetails(details),
		timestamp = DateTime.now().UnixTimestampMillis,
	}

	local ok, err = pcall(function()
		auditStore:UpdateAsync(AUDIT_KEY, function(previous)
			local entries = {}
			if typeof(previous) == "table" then
				for _, oldEntry in ipairs(previous) do
					table.insert(entries, oldEntry)
				end
			end
			table.insert(entries, entry)
			while #entries > CreatorConfig.MaxAuditEntries do
				table.remove(entries, 1)
			end
			return entries
		end)
	end)

	if not ok then
		warn("[CreatorAuditService] Failed to persist audit entry: " .. tostring(err))
		return false, "Audit log could not be saved."
	end

	return true, nil
end

function CreatorAuditService.GetRecent(actor: Player): (boolean, {AuditEntry}?, string?)
	local authorized, reason = CreatorAccessService.RequireCreator(actor)
	if not authorized then
		return false, nil, reason
	end

	local ok, result = pcall(function()
		return auditStore:GetAsync(AUDIT_KEY)
	end)
	if not ok then
		warn("[CreatorAuditService] Failed to load audit history: " .. tostring(result))
		return false, nil, "Audit history could not be loaded."
	end

	if typeof(result) ~= "table" then
		return true, {}, nil
	end

	return true, result :: {AuditEntry}, nil
end

return CreatorAuditService
