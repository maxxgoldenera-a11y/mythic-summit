# Roblox Studio Setup

Roblox Studio is required for place assembly, playtesting, asset configuration, and publishing. There is no official full Roblox Studio editor for Android.

## Suggested Explorer structure
- Workspace
  - Map
  - Checkpoints
  - LeaderboardBoards
  - MonetizationKiosks
- ReplicatedStorage
  - Remotes
  - Shared
- ServerScriptService
  - Services
  - Config
- StarterPlayer
  - StarterPlayerScripts
- StarterGui

## Setup sequence
1. Create a new Baseplate experience in Roblox Studio.
2. Create the folders above.
3. Add server modules under ServerScriptService.
4. Tag checkpoint parts with CollectionService tag `Checkpoint`.
5. Set numeric `CheckpointId` attributes in ascending order.
6. Build the first vertical slice and test solo and with a local server.
7. Configure DataStores only after enabling API access in a private test experience.
8. Never publish untested monetization or receipt-processing code.

## Phone-only workflow
GitHub files and Luau source can be edited from Android. The actual 3D map assembly and Roblox Studio testing still need a PC.


## Server scripts added to the kit
Create matching ModuleScripts for every module in `src/server/` and a Script for `Bootstrap.server.lua`. Keep all of them directly under ServerScriptService for the current require paths.

Tag and configure:
- Checkpoint parts: `Checkpoint` tag + integer `CheckpointId` attribute.
- Summit trigger: `SummitFinish` tag.
- Global board part: `TopSummitsBoard` tag; generated GUI appears on the Front face.

Before testing purchases, create the Game Passes and Developer Products in the Creator Dashboard, then replace the placeholder IDs and product values in Config.lua. Use a private test experience and test receipt retries before enabling products publicly.

Region selection currently exposes a RemoteFunction named `MythicSummitRemotes/SetRegion`; a player-facing selector must call it with one curated region ID. Do not send or request GPS coordinates.
