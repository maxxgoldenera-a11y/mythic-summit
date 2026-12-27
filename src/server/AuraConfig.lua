--!strict
-- Single source of truth for the 24 launch Auras.
-- GamePass IDs are configured in Config.lua; zero means unavailable until configured.
local AuraConfig = {}

AuraConfig.PremiumPassKey = "Aura"
AuraConfig.MythicPassKeys = {
	eternal_cosmos = "EternalCosmos",
	seraphim_requiem = "SeraphimRequiem",
	genesis_overlord = "GenesisOverlord",
}

export type AuraDefinition = {
	Id: string,
	Name: string,
	Tier: string,
	Acquisition: string,
	SummitsRequired: number?,
	GamePassKey: string?,
	Color: Color3,
	Accent: Color3,
	Style: string,
	Rate: number,
}

local function aura(id: string, name: string, tier: string, acquisition: string, color: Color3, accent: Color3, style: string, rate: number, requirement: number?): AuraDefinition
	return {
		Id = id, Name = name, Tier = tier, Acquisition = acquisition,
		SummitsRequired = requirement, Color = color, Accent = accent,
		Style = style, Rate = rate,
	}
end

AuraConfig.Auras = {
	aura("mist_aura", "Mist Aura", "Free", "Progression", Color3.fromRGB(190, 211, 220), Color3.fromRGB(230, 241, 245), "Mist", 5, 0),
	aura("forest_aura", "Forest Aura", "Free", "Progression", Color3.fromRGB(100, 180, 120), Color3.fromRGB(190, 224, 145), "Leaves", 5, 1),
	aura("glacier_aura", "Glacier Aura", "Free", "Progression", Color3.fromRGB(115, 205, 240), Color3.fromRGB(220, 248, 255), "Frost", 6, 2),
	aura("dawn_aura", "Dawn Aura", "Free", "Progression", Color3.fromRGB(255, 177, 130), Color3.fromRGB(255, 231, 180), "Dawn", 5, 2),
	aura("azure_aura", "Azure Aura", "Free", "Progression", Color3.fromRGB(65, 160, 235), Color3.fromRGB(175, 225, 255), "Water", 6, 3),
	aura("ember_aura", "Ember Aura", "Free", "Progression", Color3.fromRGB(245, 112, 65), Color3.fromRGB(255, 205, 115), "Ember", 6, 3),
	aura("starlight_aura", "Starlight Aura", "Free", "Progression", Color3.fromRGB(180, 170, 255), Color3.fromRGB(245, 235, 255), "Stars", 5, 4),
	aura("spirit_aura", "Spirit Aura", "Free", "Progression", Color3.fromRGB(135, 225, 205), Color3.fromRGB(220, 255, 245), "Spirit", 5, 4),
	aura("forgotten_aura", "Forgotten Aura", "Free", "Progression", Color3.fromRGB(155, 145, 180), Color3.fromRGB(215, 205, 235), "Echo", 5, 5),
	aura("celestial_breeze", "Celestial Breeze", "Free", "Progression", Color3.fromRGB(150, 205, 255), Color3.fromRGB(240, 245, 255), "Breeze", 5, 5),
	aura("summit_light", "Summit Light", "Free", "Progression", Color3.fromRGB(255, 220, 135), Color3.fromRGB(255, 250, 220), "Summit", 5, 6),
	aura("eternal_echo", "Eternal Echo", "Free", "Progression", Color3.fromRGB(145, 205, 220), Color3.fromRGB(225, 245, 255), "Echo", 5, 6),

	aura("astral_sovereign", "Astral Sovereign", "Premium", "PremiumPass", Color3.fromRGB(120, 115, 255), Color3.fromRGB(220, 205, 255), "Astral", 12),
	aura("divine_ascension", "Divine Ascension", "Premium", "PremiumPass", Color3.fromRGB(255, 220, 135), Color3.fromRGB(255, 250, 220), "Divine", 12),
	aura("phantom_eclipse", "Phantom Eclipse", "Premium", "PremiumPass", Color3.fromRGB(105, 85, 160), Color3.fromRGB(205, 165, 255), "Eclipse", 12),
	aura("ethereal_overdrive", "Ethereal Overdrive", "Premium", "PremiumPass", Color3.fromRGB(80, 230, 220), Color3.fromRGB(200, 255, 250), "Overdrive", 14),
	aura("solar_dominion", "Solar Dominion", "Premium", "PremiumPass", Color3.fromRGB(255, 155, 55), Color3.fromRGB(255, 235, 155), "Solar", 13),
	aura("void_monarch", "Void Monarch", "Premium", "PremiumPass", Color3.fromRGB(90, 65, 145), Color3.fromRGB(190, 145, 255), "Void", 13),
	aura("crimson_nova", "Crimson Nova", "Premium", "PremiumPass", Color3.fromRGB(235, 65, 95), Color3.fromRGB(255, 175, 185), "Nova", 13),
	aura("frost_emperor", "Frost Emperor", "Premium", "PremiumPass", Color3.fromRGB(110, 200, 255), Color3.fromRGB(230, 250, 255), "Frost", 13),

	aura("eternal_cosmos", "Eternal Cosmos", "Mythic", "MythicPass", Color3.fromRGB(95, 95, 255), Color3.fromRGB(245, 170, 255), "Cosmos", 18),
	aura("seraphim_requiem", "Seraphim Requiem", "Mythic", "MythicPass", Color3.fromRGB(255, 235, 195), Color3.fromRGB(255, 255, 255), "Seraphim", 18),
	aura("genesis_overlord", "Genesis Overlord", "Mythic", "MythicPass", Color3.fromRGB(255, 190, 75), Color3.fromRGB(255, 245, 180), "Genesis", 18),
	aura("beyond_the_summit", "Beyond the Summit", "Mythic", "StoryReward", Color3.fromRGB(135, 210, 255), Color3.fromRGB(240, 250, 255), "Aurora", 10),
}

local byId: {[string]: AuraDefinition} = {}
for _, definition in AuraConfig.Auras do
	byId[definition.Id] = definition
end

function AuraConfig.Get(id: string): AuraDefinition?
	return byId[id]
end

return AuraConfig
