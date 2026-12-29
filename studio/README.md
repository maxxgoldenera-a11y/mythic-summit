# Roblox Studio assembly notes

For manual map assembly (without the generator), you may organize geometry under Workspace/Map and checkpoints under Workspace/Checkpoints. The services discover checkpoint and story objects by CollectionService tags and attributes, not by those folder names. The generated greybox instead lives under `Workspace.MYTHIC_SUMMIT_GENERATED`.

Create server modules under ServerScriptService and place `Bootstrap.server.lua` directly inside ServerScriptService. Test with Start Server + multiple clients. Test touch controls on an actual phone before expanding the route.

## MYTHIC SUMMIT blockout generator

File: `BuildMythicSummit.command.lua`

This is a one-time Roblox Studio Command Bar script that generates the first playable greybox. It creates a dedicated `Workspace.MYTHIC_SUMMIT_GENERATED` folder and replaces only that folder when rerun.

### Run
1. Open the MYTHIC SUMMIT place.
2. Open **View → Command Bar**.
3. Paste the complete contents of `studio/BuildMythicSummit.command.lua` into the Command Bar.
4. Press Enter and wait for the completion message.
5. Save a new place version before editing the generated world.
6. Test on a fresh server with multiple players and touch controls.

### Generated content
- Base Camp and SpawnLocation.
- Six ascending zones and 18 sequential checkpoint pads with CollectionService tags and attributes expected by CheckpointService.
- Wide stepping platforms and zone-specific obstacle silhouettes.
- Six AuraZone volumes with ZoneName attributes.
- Six MemoryFragment prompts with FragmentId attributes.
- Summit finish trigger, arrival sign, Waiting Place bench, lantern, and symbolic Creator's Echo silhouette.
- Decorative mountain masses that do not block the route.

### Scope and limitations
- This is a greybox generator, not final terrain/art, polished obstacle scripting, animation, lighting, or audio.
- Cameo avatars are not generated because approved Roblox UserIds are still required.
- Moving obstacles are included as greybox prototypes. Windrunner Boots (inventory item plus foot-wind effect), NPC dialogue, final cinematic art, and the social wheel are not implemented by this script.
- Existing server services must be installed separately in their documented Roblox service locations.
- Do not publish based on the generated blockout alone. Verify every checkpoint, finish trigger, prompt, Aura zone, mobile collision, performance, and multiplayer behavior in Studio.
- Rerunning the script replaces the generated folder. Keep custom work outside that folder or it will be deleted on regeneration.

## Test plan

Use the [Studio playtest checklist](../docs/studio-playtest-checklist.md) before treating the generated world or server systems as playable/release-ready.


The generator also creates an anchored `DonorHallOfFameBoard` Part in Base Camp and applies the `DonorHallOfFame` tag. The donor service builds the three podiums and avatar displays in front of this sign. Leave that floor area clear.
