# Roblox Studio assembly notes

Build the first playable slice in Workspace/Map. Keep checkpoints in Workspace/Checkpoints and tag each checkpoint BasePart with CollectionService tag `Checkpoint`; set its numeric `CheckpointId` attribute.

Create server modules under ServerScriptService/Services and initialize them from a server Script. Test with Start Server + multiple clients. Test touch controls on an actual phone before expanding the route.
