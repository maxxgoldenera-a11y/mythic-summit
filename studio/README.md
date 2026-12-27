# Roblox Studio assembly notes

Build the first playable slice in Workspace/Map. Keep checkpoints in Workspace/Checkpoints and tag each checkpoint BasePart with CollectionService tag `Checkpoint`; set its numeric `CheckpointId` attribute.

Create server modules under ServerScriptService/Services and initialize them from a server Script. Test with Start Server + multiple clients. Test touch controls on an actual phone before expanding the route.


## Donor Hall of Fame (Top 3)

1. Create an anchored Part in the Base Camp landmark area named `DonorHallOfFameBoard`.
2. Size and orient it as a visible sign; its Front face should point toward the three display podium positions.
3. Apply the CollectionService tag `DonorHallOfFame` to that Part.
4. Keep enough clear floor space in front of the sign for three 5.5 × 5.5-stud podiums, arranged left-to-right as #2, #1, #3.
5. The server creates podiums, loads the actual Roblox avatars for the global top three donor UserIds, and refreshes the display every 90 seconds.
6. The donor ranking source is the server-only `DonorTotals` OrderedDataStore. Do not write to it from a LocalScript or client RemoteEvent.

The avatar display requires the experience to be published and API/DataStore access enabled for Studio testing. Configure donation product IDs only after the purchase model and prices are finalized. Empty or unconfigured donation products intentionally produce no donor rankings.
