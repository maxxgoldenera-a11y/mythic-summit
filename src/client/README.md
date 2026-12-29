# Client scripts

Client scripts belong in StarterPlayerScripts or StarterGui. Keep client responsibilities to camera, input presentation, local summit cinematic, cosmetic selection UI, and sound controls.

Do not let client scripts award summit counts, grant purchases, set donation amounts, decide game-pass ownership, or write leaderboard scores. Request server actions through validated RemoteEvents and treat server responses as authoritative.

## Aura
Install `AuraWardrobe.client.lua` as a LocalScript in StarterPlayerScripts. It creates the wardrobe UI, local preview, and per-viewer quality controls. The server replicates equipped Aura effects to all players.


## Checkpoint status
Install CheckpointStatus.client.lua as a LocalScript in StarterPlayerScripts. It displays short, non-blocking confirmations for saved checkpoints and server-side progression/save errors. Checkpoint decisions remain server-authoritative.
