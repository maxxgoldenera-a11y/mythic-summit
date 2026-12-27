# Server modules

Place ModuleScripts and the bootstrap Script in ServerScriptService. The repository source files are templates; create matching Roblox instances and paste the matching file contents.

## Modules
- Config
- PlayerDataService
- CheckpointService
- SummitService
- LeaderboardService
- LeaderboardBoardService
- RegionService
- RegionLeaderboardService
- MonetizationService
- DonationReceiptService
- AuraConfig
- AuraPurchaseService
- AuraEffects
- AuraService
- AuraZoneService
- Bootstrap.server.lua (Script)

## Required tags and attributes
- Checkpoint BaseParts: CollectionService tag `Checkpoint`, integer attribute `CheckpointId`.
- Summit finish BasePart: tag `SummitFinish`.
- Physical global summit board BasePart: tag `TopSummitsBoard`; generated SurfaceGui uses its Front face.

## Configuration before testing
- Set actual Game Pass IDs in `Config.GamePasses`; `Aura` is the Premium Aura bundle.
- Set `Config.MythicGamePasses.EternalCosmos`, `SeraphimRequiem`, and `GenesisOverlord` to their individual Game Pass IDs.
- Add Developer Product IDs mapped to the exact Robux values in `Config.DonationProducts`.
- Add only permitted audio asset IDs to `Config.RadioSoundIds`.
- Never leave placeholder IDs in a public release.

## Aura setup
- Create all Aura ModuleScripts listed above in ServerScriptService and add `AuraService.Init()` in Bootstrap (already present in this source).
- Add `AuraWardrobe.client.lua` to StarterPlayerScripts.
- The Aura service creates `ReplicatedStorage.AuraRemotes` automatically.
- Premium Game Pass unlocks all eight Premium Auras. Three individual Mythic Game Passes unlock the first three Mythics. Beyond the Summit is a server-only story reward.
- Free Aura milestones are based on lifetime Summits; exact values are in AuraConfig.
- The DataStore name is `MythicSummit_AuraProfiles_v1`. Keep it stable after release.
- For zone adaptation, tag each invisible zone-volume BasePart with `AuraZone` and set `ZoneName` to exactly one of: Base Camp, Whispering Forest, Azure Falls, Forgotten Ridge, Frozen Reverie, Heaven's Edge, Celestial Summit. Set `CanTouch = true`; use anchored, non-collidable volumes. The zone bridge sets the server-owned `CurrentMountainZone` player attribute.
- `AuraService.GrantAura(player, "beyond_the_summit")` is a server-only reward hook. Do not call it from a client remote. The current story prototype does not yet have a server-verified completion callback.

## Important limitations
- Checkpoints are session-only in the current main branch; the separate checkpoint PR must be reviewed and merged before relying on persistence.
- Profile session locking and robust cross-server concurrency protection are not implemented.
- Summit completion is a tagged touch trigger, not complete route/teleport validation.
- Regional ranking indexes update when a summit is awarded and a region has been selected; a region selector UI and regional display boards still need implementation.
- VIP nameplate/lounge remains incomplete.
- Donation receipt accounting is server-side and retry-safe at the per-user ledger level; test duplicate receipts and DataStore failure paths in a private published place.
- No module has been run in Roblox Studio yet.
