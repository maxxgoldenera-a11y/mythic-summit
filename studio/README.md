# Roblox Studio assembly notes

## ServerScriptService layout

The current `src/server/Bootstrap.server.lua` uses sibling references such as `require(script.Parent.PlayerDataService)`. Therefore, create every server ModuleScript directly under `ServerScriptService`—not inside a `Services` subfolder.

Create these instances with names matching the repository files exactly:

- Every required ModuleScript listed in [src/server/README.md](../src/server/README.md).
- A normal Script named `Bootstrap.server.lua`, also directly under `ServerScriptService`.

Paste each source file's complete contents into its matching instance. Keep server modules out of ReplicatedStorage. Put `AuraWardrobe.client.lua` in `StarterPlayer/StarterPlayerScripts` as a LocalScript.

## World assembly

1. Run `studio/BuildMythicSummit.command.lua` once from Studio's Command Bar.
2. The generator replaces only `Workspace.MYTHIC_SUMMIT_GENERATED`; it does not replace other Workspace content.
3. Confirm the generated checkpoint, summit, global summit leaderboard, donor Hall of Fame, obstacle, aura-zone, memory-fragment, and epilogue tags and attributes in CollectionService.
4. Keep the generator output as a first-pass greybox. It is not the final terrain or a release-ready map.
5. Do not run the generator again after manually building inside `MYTHIC_SUMMIT_GENERATED` unless you intend to replace that generated folder.

## Donor Hall of Fame (Top 100 + Top 3 podium)

1. The generator creates an anchored `DonorHallOfFameBoard` Part at Base Camp and applies the `DonorHallOfFame` tag. It also creates a separate `TopSummitsBoard` Part tagged `TopSummitsBoard` for the global summit leaderboard.
2. Keep the floor area in front of the sign clear for three 5.5 × 5.5-stud podiums, arranged left-to-right as #2, #1, #3.
3. The board lists global donor ranks #1–#100 in a scrollable panel. Only ranks #1, #2, and #3 appear as actual Roblox avatars on the physical podiums; #1 stands in the center, with #2 on the left and #3 on the right.
4. The server uses the same global `DonorTotals` OrderedDataStore snapshot for the list and podium avatars, then refreshes both every 90 seconds.
5. The donor ranking source is the server-only `DonorTotals` OrderedDataStore. Do not write to it from a LocalScript or client RemoteEvent.
6. Avatar display requires a published staging experience and API/DataStore access enabled for Studio testing. Unconfigured donation products intentionally produce no donor rankings. Verify that the list scrolls through all 100 ranks and that only the first three donors have podium avatars.

## Playtest sequence

1. Use a separate private staging experience and test accounts. Do not test against live player progress.
2. Enable Studio API access only for that staging experience.
3. Use **Test > Start** with multiple clients to check session contention and multiplayer interactions.
4. Test the moving platforms for reliable player carrying, the rotating obstacles for safe collision, and collapsing platforms for warning/reset behavior.
5. Test checkpoints, summit completion, reconnects, and shutdown saves before evaluating monetization.
6. Test touch controls on an actual phone and verify performance on a low-end device before expanding the route.

The systems are source-integrated but have not been validated by executing the experience in Roblox Studio. Follow the test plans in `docs/` and `src/server/README.md`; do not treat a successful source review as a passing Studio test.
