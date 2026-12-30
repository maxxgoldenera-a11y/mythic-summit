# Roblox Studio assembly notes

The generator places the route under Workspace/MYTHIC_SUMMIT_GENERATED. Checkpoint BaseParts use the CollectionService tag `Checkpoint` and a numeric `CheckpointId` attribute.

Install server modules directly under ServerScriptService and initialize them from Bootstrap.server.lua. Test with Start Server + multiple clients. Test touch controls on an actual phone before expanding the route.


## Donor Hall of Fame (Top 3)

1. Run the world generator; it creates an anchored `DonorHallOfFameBoard` Part in Base Camp and applies the `DonorHallOfFame` tag automatically.
2. Keep the floor area in front of the sign clear for three 5.5 × 5.5-stud podiums, arranged left-to-right as #2, #1, #3.
3. The server creates podiums, loads the actual Roblox avatars for the global top three donor UserIds, and refreshes the display every 90 seconds.
4. The donor ranking source is the server-only `DonorTotals` OrderedDataStore. Do not write to it from a LocalScript or client RemoteEvent.

The avatar display requires the experience to be published and API/DataStore access enabled for Studio testing. Configure donation product IDs only after the purchase model and prices are finalized. Empty or unconfigured donation products intentionally produce no donor rankings.

## MYTHIC SUMMIT greybox generator

The one-time Studio Command Bar generator is `BuildMythicSummit.command.lua`.

1. Open a new Baseplate place in Roblox Studio and save it as a new MYTHIC SUMMIT place.
2. Open **View → Command Bar**.
3. Open the generator file from this folder in a text editor, copy its entire contents, and paste it into the Command Bar.
4. Press Enter and wait for the completion messages.
5. Save the place. The generated world is under `Workspace.MYTHIC_SUMMIT_GENERATED`.
6. Run the Studio playtest checklist before treating the blockout as playable.

The generator creates Base Camp, six mountain zones, 18 checkpoint pads, six AuraZone volumes, six Memory Fragment prompts, SummitFinish, the Waiting Place epilogue prompt, a Donor Hall of Fame board, and first-pass obstacle/landmark greybox geometry. It is not final art or a release-ready map.

**Regeneration warning:** running it again destroys and recreates `Workspace.MYTHIC_SUMMIT_GENERATED`. It also disables the template `Workspace.SpawnLocation` if present. Keep custom work outside that folder or it will be deleted.

The generator includes the 85 validated Studio connection steps in `RouteConnectionSteps` and places checkpoint 18 on the summit surface. The saved local Place remains the runtime reference. Full unaided traversal and automatic pathfinding remain unverified or incomplete. See `docs/studio-validation-checklist.md`.

## Server installation

Place every ModuleScript from `src/server` directly inside `ServerScriptService`. Place `src/server/Bootstrap.server.lua` there as a normal Script. Do not put the modules in a nested `Services` folder: Bootstrap requires them as direct children of ServerScriptService.

## Client installation

Follow `src/client/README.md` and install the listed LocalScripts into `StarterPlayer/StarterPlayerScripts`. Install all listed scripts, including the HUD companion panels, rather than only the main HUD.

## Validation boundary

Luau syntax CI validates source compilation, not Roblox engine behavior. Studio/staging validation is still required for DataStores, Marketplace receipts, TeleportService, MessagingService, MemoryStore, prompts/tags, collision, mobile controls, and multiplayer progression.

## Read-only pathfinding audit

During local Play, run `AuditPathfinding.lua` on the server to print the per-segment path results. It does not move characters or change the world. See `docs/pathfinding-traversal-audit.md` for interpretation and traversal evidence.
