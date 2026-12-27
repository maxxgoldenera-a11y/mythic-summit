# MYTHIC SUMMIT — Aura System

## Locked design
- 24 launch Auras: 12 Free, 8 Premium, 4 Mythic.
- Adaptive Aura: Idle, Movement, Jump, Landing, plus six-zone environmental intensity response.
- Full Visibility: server-created effects replicate to all clients.
- Hybrid ownership: the Aura Game Pass unlocks all 8 Premium Auras; three separate Mythic Game Passes unlock Eternal Cosmos, Seraphim Requiem, and Genesis Overlord; Beyond the Summit is a story reward.
- Cosmetic only: no movement, jump, checkpoint, route, or progression advantage.
- Persistent owned free rewards and equipped selection.
- Server validates all equip requests and all paid entitlements.

## Files
- `AuraConfig.lua`: 24-item catalog, tier, color, effect style, and progression requirements.
- `AuraPurchaseService.lua`: server-side Game Pass ownership verification.
- `AuraEffects.lua`: replicated particle/light presentation, Mythic highlight signatures, and activity/zone adaptive effect budgets. No physics changes.
- `AuraZoneService.lua`: server-side zone-volume bridge that sets the current mountain-zone attribute.
- `AuraService.lua`: DataStore persistence, free unlocks, equip validation, adaptive state.
- `AuraWardrobe.client.lua`: touch-friendly collection UI and purchase prompts.
- `Config.lua`: Aura DataStore and Game Pass ID slots.
- `Bootstrap.server.lua`: initializes the service.

## Acquisition rules in this implementation
- Free Aura unlocks are based on lifetime summit milestones (0 through 6 summits; multiple Auras share some milestones). These values are easy to tune in AuraConfig.
- Premium Auras are included in the existing Aura Game Pass.
- Eternal Cosmos, Seraphim Requiem, and Genesis Overlord each have their own Game Pass ID.
- Beyond the Summit is reserved for a server-only story reward. `AuraService.GrantAura(player, "beyond_the_summit")` is the server-side grant hook. It is intentionally not exposed to clients. The current cinematic prototype has no verified completion callback yet, so this hook must be called only after a future server-validated story completion is implemented.

## Required Creator Dashboard setup
Replace zero placeholders in Config:
- `GamePasses.Aura`: Premium Aura bundle.
- `MythicGamePasses.EternalCosmos`
- `MythicGamePasses.SeraphimRequiem`
- `MythicGamePasses.GenesisOverlord`

Do not configure Beyond the Summit as a purchase.

## Roblox Studio installation
Create ModuleScripts under ServerScriptService with the exact names matching `src/server`, plus the Bootstrap Script. Add `AuraWardrobe.client.lua` as a LocalScript under StarterPlayerScripts. Add the new service to Bootstrap. Publish a private test place and enable API Services only there before testing DataStore persistence.

## Important limits / follow-up work
- The Aura Sanctuary requires map geometry and spawn/preview staging in Studio; this code supplies the wardrobe and aura presentation foundation, not the physical sanctuary build.
- Environmental response is wired through `AuraZoneService`, but the map still needs seven tagged zone-volume parts with the documented `ZoneName` values.
- The story reward grant is not wired to the current cinematic because the client cinematic has no server-verified completion signal.
- The wardrobe includes a private four-second particle preview on the player's own avatar. A polished 3D viewport preview and physical Aura Sanctuary remain Studio/map tasks.
- Server-created effects are visible to everyone. The wardrobe includes a local Full / Balanced / Performance selector that reduces particle rates and light brightness for that viewer only; the setting is session-only.
- Static source review is not Roblox Studio runtime validation. Test respawn/rejoin, purchases, multiple simultaneous Auras, mobile UI, and DataStore failures in a private place.
