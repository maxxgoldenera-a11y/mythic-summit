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
