# Player Progression & Global Leaderboard

## Current implementation
- Player profile stores lifetime Summit totals and best-time profile fields.
- ProfileSessionCoordinator acquires a cross-server lease and fences player-scoped stores before services load.
- CheckpointService persists sequential checkpoints 1–18 and an ExpeditionId.
- SummitService requires checkpoint 18 and server-observed proximity to the tagged SummitFinish.
- PlayerDataService awards at most one Summit per ExpeditionId, allowing safe retry after an interrupted checkpoint reset.
- LeaderboardService projects lifetime Summit totals to an OrderedDataStore using monotonic queued values.
- LeaderboardBoardService renders the global Top 10 physical board.
- The donor board is separate: Top 100 list plus Top 3 animated avatar podiums.

## Studio installation
1. Create the ModuleScripts listed in `src/server/README.md` directly under ServerScriptService; the current source uses sibling require paths.
2. Create a Script named `Bootstrap.server.lua` directly under ServerScriptService.
3. Add the Aura client LocalScript and SummitStory client LocalScript to StarterPlayerScripts.
4. Tag checkpoint BaseParts with CollectionService tag `Checkpoint` and integer `CheckpointId` attributes 1–18.
5. Tag the finish BasePart with `SummitFinish`; tag physical boards with `TopSummitsBoard` and `DonorHallOfFame`.
6. Use the private staging experience for DataStore tests; never use production player data as a test fixture.
7. Run the staging test plans before enabling any purchase IDs.

## Important limitations before public launch
- Cross-server session locking and persistent checkpoints are implemented in source but have not been tested in Studio.
- A clean join currently performs 23 sequential UpdateAsync fencing operations across player stores and donation receipt shards/index; test request budgets at several concurrent join counts.
- The touch/route gate is not a complete anti-cheat system. Add server-side movement/path validation before competitive speedrun rankings.
- BestTimeMs exists in the profile shape, but a trusted route timer and validated speedrun pipeline are not complete.
- DataStore behavior must be tested in a published private staging place. Static source review is not runtime validation.
- Do not display player names or region data publicly without appropriate privacy controls.

## Physical Base Camp boards
1. Create an anchored BasePart for the Summit board and tag it `TopSummitsBoard`.
2. Create an anchored BasePart for the donor board and tag it `DonorHallOfFame`.
3. Leave sufficient floor area in front of the donor sign for three avatar podiums.
4. Ensure `LeaderboardBoardService` and `DonorHallOfFameService` are installed and initialized by Bootstrap.
5. Summit board refreshes every 60 seconds. Donor board refreshes every 90 seconds and shows up to 100 donor rows plus the Top 3 avatar podiums.

Boards read server-owned OrderedDataStores; they do not create ranking data by themselves. Summit entries appear after durable Summit awards and successful projection. Donor entries appear after durable donation receipts and successful ranking projection.
