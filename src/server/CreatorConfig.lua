--!strict
-- Server-only Creator configuration.
-- Set OwnerUserId to the verified Roblox UserId before enabling Creator tools.
local CreatorConfig = {}

-- FAIL-CLOSED PLACEHOLDER. Zero grants access to nobody.
CreatorConfig.OwnerUserId = 0
CreatorConfig.AuditDataStore = "MythicSummit_CreatorAudit_v1"
CreatorConfig.MaxAuditEntries = 100

return CreatorConfig
