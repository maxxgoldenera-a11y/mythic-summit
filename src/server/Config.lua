--!strict
-- Server-only configuration. Keep DataStore names stable after release.
local Config = {}

Config.DataStores = {
	PlayerProfiles = "MythicSummit_PlayerProfiles_v1",
	TopSummits = "MythicSummit_TopSummits_v1",
}

Config.AutosaveIntervalSeconds = 120
Config.LeaderboardWriteCooldownSeconds = 30

return Config
