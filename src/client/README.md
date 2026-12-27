# Client scripts

Client scripts belong in StarterPlayerScripts or StarterGui. Keep client responsibilities to camera, input presentation, local summit cinematic, cosmetic selection UI, and sound controls.

Do not let client scripts award summit counts, grant purchases, set donation amounts, decide game-pass ownership, or write leaderboard scores. Request server actions through validated RemoteEvents and treat server responses as authoritative.
