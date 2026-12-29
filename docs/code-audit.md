# MYTHIC SUMMIT — Current Code Audit

Audit scope: current server/client Luau source, profile persistence, checkpoint flow, story progression, leaderboards, monetization, and PR integration. This is a static source review only. Roblox Studio execution, physics, DataStore behavior, and multiplayer behavior have not been tested.

## Implemented in source

- 18 unique sequential checkpoint IDs with persistent checkpoint and ExpeditionId records.
- Cross-server profile lease with generation fencing, renewal, bounded retries, and safe abandon-on-failed-flush behavior.
- Session-generation validation across profile, checkpoint, Aura, Memory Fragment, region, and donation receipt writes.
- Idempotent Summit award per ExpeditionId and durable checkpoint reset/recovery.
- Server-observed checkpoint 18 and finish proximity checks before Summit award.
- Solo/Duo story selection scaffold; Duo requires both players to be eligible, nearby, and to accept.
- Six server-authoritative Memory Fragments and persisted epilogue completion before the Beyond the Summit story Aura grant.
- 24-Aura main catalog: 12 Free, 8 Premium, 4 Mythic; replicated cosmetic effects and local quality controls.
- Region preference persistence and regional leaderboard membership verification against authoritative region data.
- Global Top Summits board with monotonic queued totals.
- Donation receipt ledger with deterministic 16-shard storage, fixed aggregate index, and monotonic donor ranking projection.
- Global Top 100 donor board and Top 3 animated avatar podiums.
- One centralized Developer Product receipt router; donation, consumable, and Rewarded Ad Aura families register through it.
- Separate consumable inventory ledger with atomic PurchaseId grants, atomic spend deduplication, and a durable pending-effect recovery journal.
- Permanent Rewarded Ad Aura receipt handler; deliberately dormant until its identity and product ID are configured.
- Aura and VIP/Game Pass entitlement refreshes use revision fencing so stale Marketplace checks cannot republish after a newer refresh/player leave; client-triggered Aura refreshes have a dedicated cooldown.
- Aura player/character event connections are explicitly disconnected on PlayerRemoving; duplicate or stale CharacterAdded binds are rejected before effects are attached.
- PlayerData, Checkpoint, Aura, and Memory Fragment caches now verify the active SessionGeneration. Delayed cleanup from a departing Player cannot erase a rapid rejoin's newer cache; Memory Fragment writes and Aura saves use the exact Player instance instead of looking up by UserId after a yield.
- Summit Story client cinematics restore camera state and temporary Lighting effects after skip, respawn, or runtime errors; server story actions require an active profile session.
- Summit Story remote validates action types and finite integer invite UserIds, and applies a per-player request cooldown in addition to the invitation cooldown.
- Region preference RemoteFunction rejects concurrent updates and applies a two-second per-player cooldown before invoking DataStore-backed region changes.
- Summit finish trigger connections are now disconnected when the CollectionService tag is removed; stale character models cannot award summits, and weak-key tracking avoids retaining old respawn models.
- Server-authoritative moving, rotating, and collapsing obstacle controller.

## Corrections made during the current off-Studio audit

- Consumable spending now distinguishes a first spend from an idempotent replay. A replay returns success without indicating a new spend, so callers must not apply the effect again.
- Consumable spends now atomically create durable pending-effect intents; servers can recover them after rejoin and acknowledge completion only after applying the effect. Revive and Trail Hint still need idempotent gameplay action handlers before products can be enabled.
- Global Summit leaderboard queued values use a monotonic maximum; zero-Summit profiles no longer create empty global/regional rows, and leaderboard reads filter legacy zero-score entries.
- First Summit badge awarding is server-only, checks badge metadata/ownership, retries on a later join after transient failure, and is disabled while `Config.Badges.FirstSummit` is zero. Badge failures do not block Summit completion.
- Donor podium state is cleared before avatar recreation; the recovery branch now preserves the full Top 100 board and Top 3 podium implementation.
- Roadmap and game-design documents were synchronized with the canonical 18 checkpoint names, six AuraZone volumes, story reward flow, and monetization boundaries.
- Staging plans now include consumable replay, effect-recovery, leaderboard monotonicity, and conditional join-fence budget cases.

## Remaining off-Studio engineering work

1. Static client/server contract review is complete: Aura equip/refresh, Region selection, Summit Story invites, Memory Fragment prompts, checkpoint touches, and Developer Product receipts were inspected. All state-changing decisions remain server-side; Studio abuse/network tests remain outstanding.
2. Complete the durable action/effect recovery design for Revive and Trail Hint before connecting gameplay.
3. Keep Rewarded Ad Aura dormant; do not implement an ad presentation/access flow or configure its IDs in this development pass.
4. The pinned Luau syntax-validation workflow passed on source commit `47edc359b54603b644341b0de9419f1f42561d31` (run #52463742560), compiling all repository Luau files including personal-best timing, generation-scoped caches, and First Summit badge awarding. Later PR #16 commits in this pass are documentation-only. It compiles every `.lua` file in `src/` and `studio/`; this catches syntax errors but is not Roblox API type analysis or engine testing. Add a Roblox-aware analyzer once the project has a maintained API-definition/sourcemap setup.
5. Reconcile the stacked PR branches after each parent merge; inspect changed files and preserve the latest donor board, obstacle controller, donation router, and recovery changes.
6. Confirm module installation paths, tags, attributes, asset permissions, and configuration are documented for the final integrated tree.

## Studio/staging blockers

- Luau syntax compilation passed on source commit `f0ee607647fbd1baf68d76f758f0f9e369368f99` (run #52461321857); Roblox-aware type analysis and Roblox Studio runtime tests have not been performed.
- No live DataStore fault injection, two-server contention, join-burst, shutdown, or purchase receipt test has passed.
- Join fencing is conditional: 6 player-store UpdateAsync fences plus lease acquisition when donation products are disabled; 23 store fences plus lease acquisition when donation products are enabled. Test both configurations at several concurrent join counts.
- No donation, consumable, Aura Game Pass, or Rewarded Ad product IDs are configured.
- The Rewarded Ad Aura identity is not selected; the receipt handler is dormant and must remain unconfigured. No ad presentation/access flow is part of this development pass.
- Revive and Trail Hint gameplay triggers are not connected; their product IDs must remain empty.
- World generator, checkpoint geometry, obstacle timings, story prompts, Aura zones, donor display, and touch controls have not been playtested.
- Full route anti-teleport/obstacle-token validation, Summit badge, public ranked speedrun categories, privacy UX, and moderated memory billboard remain release work. Personal-best timing now starts on fresh Base Camp movement and persists atomically with the Summit receipt; it is server-observed and still requires Studio validation.
- The 45–60 minute first-clear target is not measured.

## Required release test matrix

- Fresh and returning players; two servers attempting the same account; lease expiry/takeover; stale generation writes.
- Join bursts at 1, 5, 10, and 20 players; DataStore request budget and throttling.
- Clean leave, failed flush, forced shutdown, fast rejoin, and interrupted summit award/reset.
- Checkpoints 1–18, sequential rejection, death/respawn, reconnect, and summit completion.
- Duplicate and concurrent donation/consumable receipts; grant-completion outage; retry after rejoin; donation isolation.
- Consumable spend replay, concurrent final-unit spend, and crash between spend and effect.
- Aura ownership, equip, story reward, pass verification, rejoin, visibility, and local quality controls.
- Regional transition, stale projection filtering, read failure, and global/regional leaderboard recovery.
- Top 100 donor list, Top 3 avatar replacement, failed avatar/name lookup, rapid tag removal/re-add, and multiple boards.
- Keyboard, touch, and gamepad route completion; low-end Android performance and several simultaneous Auras.

## Status

MYTHIC SUMMIT remains a development kit, not a finished or published experience. Source work is progressing, but no Studio or staging test is marked as passed. Keep all dependent PRs in Draft and unmerged until the release test matrix passes.
