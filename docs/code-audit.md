# MYTHIC SUMMIT — Code Audit Report

Audit scope: repository Luau modules and current route/story design. This is a static source review only; Roblox Studio execution, physics, DataStore behavior, and multiplayer behavior have not been tested.

## Corrections committed in source
- CheckpointService defines 18 unique checkpoint IDs and descriptive labels across six zones.
- Checkpoints advance sequentially; later IDs cannot be used to skip route sections.
- Checkpoint progress is stored in a dedicated DataStore and restored on rejoin.
- Checkpoint progress is applied only after an UpdateAsync save succeeds; failed loads fail closed and failed saves do not grant the new checkpoint.
- Respawn waits for checkpoint data to load before moving the character to the saved checkpoint.
- A completed summit resets the saved route to Base Camp before awarding the summit, preventing repeat awards by rejoining at checkpoint 18.
- SummitService requires checkpoint 18 before awarding a summit.
- Solo story requires a recent server-recorded summit award, not merely proximity to the summit finish.
- Duo invitations require both players to have recent server-recorded summit awards, be present at the summit, and accept the invitation. Eligibility is consumed when a story starts.
- Client finish detection uses CollectionService tags rather than scanning every Workspace descendant every second.

## Remaining blockers before public release
1. **Profile session locking:** PlayerDataService can still be loaded by two concurrent servers for one user. Add a lease/lock strategy and safe release before public launch.
2. **Checkpoint concurrency:** checkpoint saves are monotonic, but concurrent sessions for one account are not prevented. Session locking remains required before public launch.
3. **Route anti-cheat:** requiring checkpoint 18 prevents direct finish touches, but does not prove legitimate movement between checkpoints. Add server-side movement/route validation before competitive speedrun rankings.
4. **Region initialization race:** RegionService loads asynchronously on PlayerAdded. A player may summit before their saved region attribute is restored; add a profile-ready gate or unified profile load.
5. **Regional write load:** regional OrderedDataStore writes are synchronous and not coalesced like the global board writer. Add throttling/retry and verify the user's current region before indexing.
6. **Donation ledger growth:** receipt IDs are stored in one per-user table that grows indefinitely. Design a bounded idempotency ledger or separate receipt-key records before scale.
7. **Donation ranking behavior:** donor board, weekly totals, anonymous preference, and kiosk UI are not implemented yet.
8. **Best-time / speedrun:** BestTimeMs exists in profile shape but no trusted route timer or validated speedrun pipeline is complete.
9. **Memory billboard:** player text requires TextService filtering, rate limits, reporting, persistence, and moderator removal before display. Not implemented yet.
10. **Pass entitlements:** ownership verification scaffold exists, but VIP and Aura effects and their UI are not implemented; real IDs must be configured. Radio gamepass is removed from the current design.
11. **Engine validation:** no module has been run in Roblox Studio in this workflow. Static review cannot certify Luau runtime behavior or performance.

## Required Studio test matrix
- Private test place with API Services enabled.
- One player: checkpoint sequence 1–18, death/respawn after each milestone, summit choice, and attempts to skip.
- Rejoin after several checkpoints; confirm the highest saved checkpoint is restored.
- Simulate DataStore load/save failures; confirm no false progress or summit award is granted.
- Two clients: Duo invite, accept, decline, expiry, leaving, moving away, and simultaneous summit arrivals.
- Invalid route: touch checkpoint 5 before 1–4 and summit finish before 18; no progression or summit award should occur.
- Two-server concurrent login, Android touch, low graphics, camera clearance, UI scale, and memory/performance profiling.

## Status
The repository remains a development kit, not a finished or published experience. Source changes are prepared for review and require Roblox Studio engine testing. DataStore API access must be enabled in a private test experience; do not use production player data for initial tests.
