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
- Bootstrap.server.lua (Script)

## Required tags and attributes
- Checkpoint BaseParts: CollectionService tag `Checkpoint`, integer attribute `CheckpointId`.
- Summit finish BasePart: tag `SummitFinish`.
- Physical global summit board BasePart: tag `TopSummitsBoard`; generated SurfaceGui uses its Front face.

## Configuration before testing
- Set actual Game Pass IDs in `Config.GamePasses`.
- Add Developer Product IDs mapped to the exact Robux values in `Config.DonationProducts`.
- Add only permitted audio asset IDs to `Config.RadioSoundIds`.
- Never leave placeholder IDs in a public release.

## Important limitations
- Checkpoints are session-only.
- Profile session locking and robust cross-server concurrency protection are not implemented.
- Summit completion is a tagged touch trigger, not complete route/teleport validation.
- Regional ranking indexes update when a summit is awarded and a region has been selected; a region selector UI and regional display boards still need implementation.
- Game Pass ownership is verified server-side, but cosmetic presentation/UI is not complete.
- Donation receipt accounting is server-side and retry-safe at the per-user ledger level; test duplicate receipts and DataStore failure paths in a private published place.
- No module has been run in Roblox Studio yet.
