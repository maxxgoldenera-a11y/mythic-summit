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

## Mythic signature visuals and hardening update

The Mythic tier now has lightweight, server-created Beam geometry in addition to its particle and Highlight foundation:
- Eternal Cosmos: two intersecting orbital light rings.
- Seraphim Requiem: layered, feather-like light wings.
- Genesis Overlord: a paired orbit structure with a larger central presence.
- Beyond the Summit: a restrained aurora ring, reserved for the story reward.

These signatures are cosmetic, attached to the Aura root attachment, and removed with the Aura. They do not alter character physics or collision. The geometry is intentionally low-segment (eight segments per ring) to limit replicated instances on mobile. This is a first implementation pass, not a final art pass; proportions, readability, and performance still require Studio testing on Android and multiplayer.

The client quality selector now reads the replicated Aura state from the character model. The Aura profile loader retries transient DataStore read failures three times and leaves the profile unavailable if all attempts fail; it does not silently initialize a blank profile after a failed read. Aura profile writes also retry transient UpdateAsync failures up to three times before reporting failure.

## Story reward safety

The generic Solo/Duo summit cinematic is not the secret Lonely Soul epilogue. Do not grant Beyond the Summit merely because a player completes that generic cinematic. The reward must be connected only after the optional secret epilogue has a server-verifiable completion condition (for example, server-recorded Memory Fragment progression plus a server-issued epilogue session). Until that system exists, the reward remains intentionally ungranted by the current cinematic prototype.

## Secret epilogue reward integration

The optional story reward now has a server-authoritative progression service:
- MemoryFragmentService.lua persists six unique Memory Fragments per player.
- Each fragment trigger must be a tagged BasePart (MemoryFragment) with a ProximityPrompt and a FragmentId attribute.
- Supported FragmentId values: whispering_forest, azure_falls, forgotten_ridge, frozen_reverie, heavens_edge, and celestial_summit.
- After all six fragments are collected, a separate epilogue completion trigger tagged LonelySoulEpilogue becomes eligible. It must also be a BasePart with a ProximityPrompt.
- Only the server handles prompt completion, checks the persisted six-fragment requirement, and calls AuraService.GrantAura(player, "beyond_the_summit"). There is no client-callable reward remote.
- Story progress and Aura ownership use separate DataStores. If the epilogue completion is saved but the Aura save is temporarily unavailable, the service retries during the session and repairs the reward on a later join.

Studio setup is still required: place six fragment objects in their intended zones, add their prompts and exact attributes, then place the epilogue completion prompt at the end of the optional Lonely Soul epilogue and tag it LonelySoulEpilogue. Do not place that completion trigger at the generic summit cinematic.
