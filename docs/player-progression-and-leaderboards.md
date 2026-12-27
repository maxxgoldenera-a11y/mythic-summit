# Player Progression & Global Leaderboard

## Current implementation
- Player profile stores total Summits.
- PlayerDataService loads profiles and awards summit increments with DataStore UpdateAsync.
- SummitService listens for BaseParts tagged `SummitFinish`.
- A character can earn one summit per spawn; a new character can begin another climb.
- LeaderboardService writes total summits to an OrderedDataStore.
- Bootstrap.server.lua initializes the services.

## Studio installation
1. Create `ServerScriptService/Config` as a ModuleScript and paste Config.lua.
2. Create ModuleScripts named PlayerDataService, LeaderboardService, and SummitService in ServerScriptService; paste matching source files.
3. Create a Script named Bootstrap.server.lua in ServerScriptService and paste its source.
4. In Workspace, create a BasePart at the actual summit finish trigger.
5. Use Tag Editor / CollectionService to add tag `SummitFinish` to that part.
6. In a private test experience, publish once and enable Studio Access to API Services for DataStore tests.
7. Test with Start Server and multiple clients. Verify one award per character and persisted totals after rejoining.

## Important limitations before public launch
- This starter does not implement cross-server session locking. Concurrent sessions for one account need a stronger profile/session strategy.
- OrderedDataStore writes are throttled; the initial implementation may skip a rapid leaderboard refresh. A periodic reconciliation job should be added before launch.
- The touch check is not a complete anti-cheat system. Add server-side route validation and suspicious movement detection before competitive leaderboards.
- DataStore behavior must be tested in a published private test place. This code has not been executed in Roblox Studio in this workflow.
- Do not display player names/region data publicly without an appropriate privacy design. Use UserId as the stable ranking key and resolve display names safely for the board.


## Physical Base Camp leaderboard board
1. Create a Part in Workspace where the board should stand.
2. Tag the Part with CollectionService tag `TopSummitsBoard`.
3. Make the Part wide and tall enough for the generated SurfaceGui; its display is attached to the Front face.
4. Ensure `LeaderboardBoardService` is in ServerScriptService and `Bootstrap.server.lua` initializes it.
5. The server refreshes the Top 10 board every 60 seconds. Usernames are resolved from UserIds and cached for the server session.

The board reads the OrderedDataStore; it does not create ranking data by itself. Players only appear after summit awards are saved and leaderboard writes succeed.
