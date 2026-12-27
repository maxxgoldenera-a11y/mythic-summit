--!strict
-- Server-only configuration. Keep DataStore names stable after release.
local Config = {}

Config.DataStores = {
	PlayerProfiles = "MythicSummit_PlayerProfiles_v1",
	TopSummits = "MythicSummit_TopSummits_v1",
	Regions = "MythicSummit_Regions_v1",
	DonationReceipts = "MythicSummit_DonationReceipts_v1",
	DonorTotals = "MythicSummit_DonorTotals_v1",
	AuraProfiles = "MythicSummit_AuraProfiles_v1",
	MemoryFragments = "MythicSummit_MemoryFragments_v1",
}
Config.AutosaveIntervalSeconds = 120
Config.LeaderboardWriteCooldownSeconds = 30
-- Replace zero values with IDs created in the Roblox Creator Dashboard.
-- Aura is the Premium bundle Game Pass.
Config.GamePasses = { VIP = 0, Radio = 0, Aura = 0 }
-- Each paid Mythic Aura has its own permanent Game Pass.
Config.MythicGamePasses = {
	EternalCosmos = 0,
	SeraphimRequiem = 0,
	GenesisOverlord = 0,
}
Config.DonationProducts = {
	-- [PRODUCT_ID] = confirmed Robux value, e.g. [123456] = 10
}
Config.RadioSoundIds = {
	-- Add only audio assets permitted for this experience.
}
Config.RegionChangeCooldownSeconds = 30 * 24 * 60 * 60

return Config
