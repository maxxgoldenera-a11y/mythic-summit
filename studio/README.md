# Roblox Studio assembly notes

Build the first playable slice in Workspace/Map. Keep checkpoints in Workspace/Checkpoints and tag each checkpoint BasePart with CollectionService tag `Checkpoint`; set its numeric `CheckpointId` attribute.

Create server modules under ServerScriptService/Services and initialize them from a server Script. Test with Start Server + multiple clients. Test touch controls on an actual phone before expanding the route.


## Donor Hall of Fame (Top 3)

1. Run the world generator; it creates an anchored `DonorHallOfFameBoard` Part in Base Camp and applies the `DonorHallOfFame` tag automatically.
2. Keep the floor area in front of the sign clear for three 5.5 × 5.5-stud podiums, arranged left-to-right as #2, #1, #3.
3. The server creates podiums, loads the actual Roblox avatars for the global top three donor UserIds, and refreshes the display every 90 seconds.
4. The donor ranking source is the server-only `DonorTotals` OrderedDataStore. Do not write to it from a LocalScript or client RemoteEvent.

The avatar display requires the experience to be published and API/DataStore access enabled for Studio testing. Configure donation product IDs only after the purchase model and prices are finalized. Empty or unconfigured donation products intentionally produce no donor rankings.
