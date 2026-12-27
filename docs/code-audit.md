# MYTHIC SUMMIT — Code Audit Report

Audit scope: repository Luau modules and current route/story design. This is a static source review only; Roblox Studio execution, physics, DataStore behavior, and multiplayer behavior have not been tested.

## Corrections committed in this audit
- CheckpointService defines 18 unique checkpoint IDs and descriptive labels across six zones.
- Checkpoints must be touched in sequence; later IDs cannot be used to skip route sections.
- Checkpoint respawn is session-only and handles players already present when the service initializes.
- SummitService requires checkpoint 18 before awarding a summit.
- Summit story no longer launches Solo automatically. The server presents a story choice after a successful summit award.
- Solo story now requires a recent server-recorded summit award, not merely proximity to the summit finish.
- Duo invitations now require both players to have a recent server-recorded summit award, be present at the summit, and accept the invitation. The award eligibility is consumed when a story starts.
- Client finish detection uses CollectionService tags rather than scanning every Workspace descendant every second.
- README, game design, map layout, obstacle rules, story guide, and roadmap agree on the 18-checkpoint / six-zone target.

## Remaining blockers before public release
1. **Profile session locking:** PlayerDataService can still be loaded by two concurrent servers for one user. Add a lease/lock strategy and safe release before public launch.
2. **Checkpoint persistence:** checkpoints currently reset when a player leaves the server. This is intentional for the first test pass, but must be decided before release.
3. **Route anti-cheat:** requiring checkpoint 18 prevents direct finish touches, but does not prove legitimate movement between checkpoints. Add server-side movement/route validation before competitive speedrun rankings.
4. **Region initialization race:** RegionService loads asynchronously on PlayerAdded. A player may summit before their saved region attribute is restored; add a profile-ready gate or unified profile load.
5. **Regional write load:** regional OrderedDataStore writes are synchronous and not coalesced like the global board writer. Add throttling/retry and verify the user's current region before indexing.
6. **Donation ledger growth:** receipt IDs are stored in one per-user table that grows indefinitely. Design a bounded idempotency ledger or separate receipt-key records before scale.
7. **Donation ranking behavior:** donor board, weekly totals, anonymous preference, and kiosk UI are not implemented yet.
8. **Best-time / speedrun:** BestTimeMs exists in profile shape but no trusted route timer or validated speedrun pipeline is complete.
9. **Memory billboard:** player text requires TextService filtering, rate limits, reporting, persistence, and moderator removal before display. Not implemented yet.
10. **Pass entitlements:** ownership verification scaffold exists, but VIP/Radio/Aura effects and their UI are not implemented; real IDs must be configured.
11. **Engine validation:** no module has been run in Roblox Studio in this workflow. Static review cannot certify Luau runtime behavior or performance.

## Required Studio test matrix
- Private test place with API Services enabled only for that test.
- One player: checkpoint sequence 1–18, death/respawn after each milestone, summit choice, skip.
- Two clients: Duo invite, accept, decline, expiry, leaving, moving away, and simultaneous summit arrivals.
- Invalid route: attempt to touch checkpoint 5 before 1–4 and summit finish before 18; no progression or summit award should occur.
- DataStore outage/retry, rejoin behavior, and two-server concurrent login.
- Android touch, low graphics, camera clearance, UI scale, and memory/performance profiling.

## Status
The repository remains a development kit, not a finished or published experience. The recent summit-story eligibility correction is committed as source code, but it still requires Roblox Studio engine testing. All remaining blockers above must be resolved and the release test matrix must pass before public launch.
