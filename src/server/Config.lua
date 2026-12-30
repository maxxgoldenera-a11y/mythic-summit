--!strict
-- Server-only configuration. Keep DataStore names stable after release.
local Config = {}

Config.DataStores = {
	PlayerProfiles = "MythicSummit_PlayerProfiles_v1",
	TopSummits = "MythicSummit_TopSummits_v1",
	TopSpeedruns = "MythicSummit_TopSpeedruns_v1",
	Regions = "MythicSummit_Regions_v1",
	DonationReceipts = "MythicSummit_DonationReceipts_v2",
	DonorTotals = "MythicSummit_DonorTotals_v1",
	AuraProfiles = "MythicSummit_AuraProfiles_v1",
	MemoryFragments = "MythicSummit_MemoryFragments_v1",
	SummitMemories = "MythicSummit_SummitMemories_v1",
	SummitMemoryIndex = "MythicSummit_SummitMemoryIndex_v1",
	Checkpoints = "MythicSummit_Checkpoints_v1",
	ProfileSessions = "MythicSummit_ProfileSessions_v1",
	DeveloperProductReceipts = "MythicSummit_DeveloperProductReceipts_v1",
	ConsumableInventory = "MythicSummit_ConsumableInventory_v1",
}
Config.AutosaveIntervalSeconds = 120
Config.LeaderboardWriteCooldownSeconds = 30
-- Keep ranked speedruns disabled until Studio/staging route-integrity validation passes.
Config.SpeedrunLeaderboardEnabled = false
-- Replace zero values with IDs created in the Roblox Creator Dashboard.
-- Aura is the Premium bundle Game Pass. Radio is intentionally not monetized.
Config.GamePasses = { VIP = 0, Aura = 0 }
-- Set FirstSummit to the enabled badge ID after the experience badge is created.
Config.Badges = { FirstSummit = 0 }
Config.MythicGamePasses = {
	EternalCosmos = 0,
	SeraphimRequiem = 0,
	GenesisOverlord = 0,
}
Config.DonationProducts = {
	-- [PRODUCT_ID] = true (server-side allowlist; receipt CurrencySpent is authoritative)
}
Config.ConsumableProducts = {
	-- [PRODUCT_ID] = "revive",
	-- [PRODUCT_ID] = "trail_hint",
}
-- Rewarded-ad Aura remains unconfigured until its Aura identity and product ID are approved.
Config.RewardedAuraProductId = 0
Config.RewardedAuraId = ""
Config.RegionChangeCooldownSeconds = 30 * 24 * 60 * 60
-- Add trusted moderator UserIds here when the experience is group-owned.
-- User-owned experiences automatically authorize the immutable Creator UserId.
Config.AdminUserIds = {}

return Config
