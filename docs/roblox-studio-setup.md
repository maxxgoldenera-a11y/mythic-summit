# Roblox Studio Setup

Roblox Studio is required for place assembly, playtesting, asset configuration, and publishing. There is no official full Roblox Studio editor for Android.

## Required Explorer structure
- Workspace
  - `MYTHIC_SUMMIT_GENERATED` (created by the one-time blockout generator)
- ReplicatedStorage
  - Remotes are created by the server services when needed
- ServerScriptService
  - All ModuleScripts listed in `src/server/README.md`, directly under this service
  - `Bootstrap.server.lua` as a normal Script directly under this service
- StarterPlayer
  - StarterPlayerScripts
    - `AuraWardrobe.client.lua` as a LocalScript
    - `SummitStory.client.lua` as a LocalScript

The current source uses sibling `require(script.Parent.ModuleName)` references. Do not place modules in a nested Services folder unless the require paths are updated consistently.

## Setup sequence
1. Create or open the private MYTHIC SUMMIT staging experience.
2. Run `studio/BuildMythicSummit.command.lua` from the Studio Command Bar. It replaces only `Workspace.MYTHIC_SUMMIT_GENERATED`.
3. Confirm checkpoint tags/attributes, six AuraZone volumes, six Memory Fragment prompts, epilogue prompt, summit finish, leaderboards, and obstacle tags.
4. Create the server ModuleScripts listed in `src/server/README.md` directly under ServerScriptService and paste each complete source file.
5. Create `Bootstrap.server.lua` as a Script directly under ServerScriptService.
6. Add the two client LocalScripts to StarterPlayerScripts.
7. Enable Studio Access to API Services only in this private staging experience.
8. Use Start Server with multiple clients and run the full staging test plans before configuring any production IDs.
9. Never publish untested monetization or receipt-processing code.

## Phone-only workflow
GitHub files and Luau source can be edited from Android. Actual 3D map assembly and Roblox Studio testing still require a supported PC.

## Required tags
- Checkpoint parts: `Checkpoint` tag + integer `CheckpointId` attribute from 1 to 18.
- Summit trigger: `SummitFinish` tag.
- Global Summit board: `TopSummitsBoard` tag.
- Donor board: `DonorHallOfFame` tag.
- Dynamic obstacles: `MovingObstacle`, `RotatingObstacle`, or `CollapsingObstacle`.
- Six environmental volumes: `AuraZone` tag and exact `ZoneName`.
- Six Memory Fragments: `MemoryFragment` tag and valid `FragmentId`.
- Waiting Place epilogue: `LonelySoulEpilogue` tag and ProximityPrompt.

Before testing purchases, create staging Game Passes and Developer Products in the Creator Dashboard. Configure only staging IDs in a private test branch/universe. Keep production IDs unset until receipt retries and entitlement persistence pass. Do not request or use GPS coordinates for regional ranking; players select a broad allowlisted region voluntarily.
