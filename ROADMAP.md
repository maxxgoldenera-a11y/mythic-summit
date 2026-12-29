# Roadmap & Delivery Status

Status: **development kit; not Studio-verified**. A checked item means source/code or documentation is prepared, not that Roblox engine behavior has passed testing.

## Locked experience target
- Six zones; Dreamy Cinematic visual direction; extreme but fair difficulty.
- Base Camp plus 18 sequential checkpoint milestones.
- First-clear target: approximately 45–60 minutes; design target, not measured.
- Solo story: The Last Light. Duo story: Two Souls, One Horizon. Both connect to Eternal Echo.
- Six optional Memory Fragments unlock the Waiting Place epilogue and the Beyond the Summit story Aura.
- Android, PC, and console; low-end mobile performance is a release requirement.

## Phase 1 — Mountain route and world
- [x] Canonical 18 checkpoint IDs, names, sequential progression, and server-side persistence code prepared.
- [x] Studio Command Bar greybox generator prepared; it replaces only `Workspace.MYTHIC_SUMMIT_GENERATED`.
- [x] Generator creates the six zone volumes, 18 checkpoint tags, story prompts, summit trigger, and obstacle placeholders.
- [ ] Run the generator in the private Studio place and inspect the generated hierarchy.
- [ ] Build/refine final Base Camp and six 3D zones; the generated world is only a greybox.
- [ ] Verify every checkpoint, respawn, touch-control reach, camera clearance, and route readability.
- [ ] Tune obstacle timing and landing geometry with real playtests.

## Phase 2 — Progression, profiles, and summit
- [x] Player profile persistence and idempotent summit award per ExpeditionId.
- [x] Cross-server profile lease, generation fencing, renewal, and recovery code prepared.
- [x] Persistent sequential checkpoints and summit reset/recovery code prepared.
- [x] Summit finish requires checkpoint 18 and validates server-observed proximity to the finish.
- [x] Global Top Summits OrderedDataStore projection and physical board service prepared.
- [ ] Test session contention, stale writes, shutdown flush, DataStore outages, and join bursts in a separate staging universe.
- [ ] Test full route completion, respawn, reconnect, and summit interruption recovery in Studio.
- [ ] Add/verify comprehensive anti-teleport and movement validation before competitive ranking.
- [x] Add server-observed personal-best timing for fresh Base Camp expeditions; the timer starts after deliberate movement, persists atomically with the idempotent Summit receipt, survives deaths in the same run, and excludes partial-checkpoint rejoins.
- [x] Prepare server-side First Summit badge awarding with a disabled-by-default ID and join-time recovery for existing Summit owners.
- [ ] Create/enable the First Summit badge and configure its ID; verify award and retry behavior in Studio.
- [ ] Add a public speedrun leaderboard. Ranked categories remain blocked until Windrunner Boots and other movement modifiers have an approved fairness policy; the current timer is server-observed, not a complete anti-cheat proof.

## Phase 3 — Summit story and Memory Fragments
- [x] Server-controlled Solo/Duo story selection scaffold.
- [x] Duo invitation requires both players to be eligible, nearby, and to accept.
- [x] Six server-authoritative Memory Fragment collection records and epilogue completion persistence prepared.
- [x] Beyond the Summit Aura is granted only after the persisted six-fragment epilogue completion.
- [ ] Build final camera staging, avatar blocking, scene props, music, and Eternal Echo crystal in Studio.
- [ ] Test camera cleanup on respawn, disconnect, skip, and mobile.
- [ ] Implement the moderated Summit Memory Billboard, reporting, and privacy controls.

## Phase 4 — Regional rankings
- [x] Voluntary region IDs and server allowlist.
- [x] Region preference persistence and transition-recovery code prepared.
- [x] Regional OrderedDataStore entries are treated as derived projections and checked against authoritative membership.
- [ ] Build region selection UI, privacy disclosure, and hide-region option.
- [ ] Add/position physical regional boards if retained in the final world.
- [ ] Test cross-server region changes, stale projections, and read-failure behavior.

## Phase 5 — Cosmetic passes and Aura
- [x] Server-side Game Pass ownership verification foundation.
- [x] Main catalog: 12 Free, 8 Premium, 4 Mythic Auras.
- [x] Hybrid ownership model and server-verified entitlement checks.
- [x] Persistent free-Aura inventory and equipped selection.
- [x] Adaptive states: Idle, Movement, Jump, Landing.
- [x] Six-zone environmental intensity bridge.
- [x] Full Visibility through server-created replicated effects; visual quality must not change ownership.
- [x] Beyond the Summit is a persistent story-earned Aura.
- [ ] Configure real Premium and Mythic Game Pass IDs in Creator Dashboard.
- [ ] Build the physical Aura Sanctuary in Base Camp.
- [ ] Verify all six AuraZone volumes and exact ZoneName attributes in Studio; Base Camp remains the default zone.
- [ ] Studio-test purchases, DataStore recovery, respawn/rejoin, multiplayer visibility, and low-end Android performance.
- [ ] Implement and test the VIP nameplate/lounge.
- [ ] Implement Windrunner Boots as an earnable Feet-slot item: no shoe mesh on the avatar, restrained wind VFX around the feet, and the proposed +10% movement modifier only after server-side balancing. Decide ranked speedrun treatment before enabling the modifier.
- [ ] Design the separate Rewarded Ad Aura as a future optional cosmetic outside the 24-Aura main catalog; its identity is not approved. Keep its receipt handler dormant and its IDs empty; no ad presentation or access flow is part of this development pass.

## Phase 6 — Donations and community
- [x] Centralized Developer Product receipt router.
- [x] Donation receipt ledger with deterministic 16-shard storage and a fixed aggregate index.
- [x] Monotonic lifetime donor total projection and global Top 100 donor board with Top 3 avatar podiums prepared.
- [ ] Configure real donation Developer Product IDs and verify exact Robux values in Creator Dashboard.
- [ ] Run duplicate/concurrent receipt, retry, capacity, and DataStore fault-injection tests in staging.
- [ ] Add anonymous display choice and privacy UX.
- [ ] Build donation kiosks and finalize board placement in Studio.
- [ ] Consider weekly donor ranking only after lifetime ranking is stable.
- [ ] Design and implement Community Expedition after party and multiplayer foundations are stable.

## Phase 7 — Consumables and rewarded video
- [x] Separate non-donation receipt-completion ledger.
- [x] Revive and Trail Hint inventory grant ledger with PurchaseId idempotency.
- [x] Atomic inventory spend with unique use IDs and explicit new-use/replay results.
- [x] Rewarded Ad Aura receipt handler that grants permanent Aura ownership when explicitly configured.
- [x] Durable consumable pending-effect journal with replay after rejoin and idempotent completion acknowledgment.
- [ ] Implement idempotent server gameplay handlers for Revive and Trail Hint; never enable products until crash/rejoin tests pass.
- [ ] Integrate and test Revive at a safe checkpoint respawn and Trail Hint at actual obstacle prompts.
- [ ] Select and approve the separate Rewarded Ad Aura identity.
- [ ] Deferred: do not implement or enable a Rewarded Video presentation/access flow in this development pass. Keep the receipt handler dormant and all related IDs empty.
- [ ] Keep every product map empty until its complete flow passes staging tests.


## Pull request dependency and merge order
The current work is split across stacked draft PRs. Keep them unmerged until the Studio/staging release gates pass.
1. PR #5 — Hybrid Adaptive Aura foundation (base: main).
2. PR #6 — Aura quality hardening and Mythic visuals (based on PR #5).
3. PR #9 — shared profile-session lease foundation (based on PR #6).
4. PR #11 — session fencing and summit recovery (based on PR #9).
5. PR #12 — donor Hall of Fame (based on PR #11).
6. PR #14 — interactive obstacles and full donor board (based on PR #12).
7. PR #15 — donation receipt hardening (based on PR #14).
8. PR #16 — shutdown/recovery, unified receipt router, consumable inventory, and dormant Rewarded Ad Aura receipt handler (based on PR #15).

Independent work to review separately: PR #4 (Creator Control Center), PR #7 (obstacle/trail-item design documentation), PR #8 (integration audit documentation), and PR #10 (Studio greybox generator). PR #10 is needed for world assembly but is not part of the server-service dependency chain.

Some child branches were created before their parent branches received later commits. GitHub currently reports the reviewed PRs as mergeable, but merge order still matters: after each parent PR is merged, refresh/retarget the next child PR against the integrated parent branch and inspect its changed-file diff before merging. Never assume a green/mergeable status proves that every parent feature is already present in the child branch.

## Offline engineering status
- [x] Code-only review of session, checkpoint, receipt, leaderboard, Aura, story, and obstacle service paths completed; runtime behavior remains unverified.
- [x] Staging test plans and server installation notes updated.
- [x] Verify the stacked PR dependency chain and inventory changed-file lists for PRs #4–#16; re-review full diffs again during the eventual merge sequence.
- [x] Add pinned Luau syntax-compilation CI and compile the current source set.
- [ ] Add Roblox-aware type/static analysis with authoritative engine type definitions; syntax compilation alone does not provide type or runtime assurance.
- [x] Complete code-only review of every client script and RemoteEvent/RemoteFunction; abuse, network, and UI behavior still require Studio tests.
- [x] Reconcile default profile join fencing count: 6 player-store fences plus lease acquisition when donation products are disabled; 23 store fences plus lease acquisition when donation products are enabled.
- [x] Document the complete server ModuleScript list, client LocalScripts, generator root, CollectionService tags, and required attributes.
- [ ] Verify final module placement, generated tags/attributes, and asset permissions in Studio.

## Release gate
No feature in this roadmap is confirmed Roblox Studio engine-tested. Do not publish until:
1. All code and assets are assembled in a private staging experience.
2. Luau analysis and source checks pass.
3. Session contention, DataStore failures, join bursts, shutdown recovery, and receipt retries pass.
4. All 18 checkpoints, obstacles, story prompts, Aura zones, and leaderboards pass solo and multiplayer tests.
5. Game Pass, Developer Product, badge, and asset IDs/permissions are configured and verified.
6. Optional Rewarded Video remains disabled unless separately approved and independently eligible; it is not a launch requirement.
7. Touch controls and performance pass on a low-end Android device.
8. The 45–60 minute first-clear target is measured, not assumed.
