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
- [x] Implement the global Top 100 speedrun leaderboard projection and tagged physical board; all eligible records use the Windrunner Boots +10% baseline.
- [ ] Keep ranked writes/display disabled until server-side route-integrity validation and exploit-resistance tests pass in staging.

## Phase 3 — Summit story and Memory Fragments
- [x] Server-controlled Solo/Duo story selection scaffold.
- [x] Duo invitation requires both players to be eligible, nearby, and to accept.
- [x] Six server-authoritative Memory Fragment collection records and epilogue completion persistence prepared.
- [x] Beyond the Summit Aura is granted only after the persisted six-fragment epilogue completion.
- [ ] Build final camera staging, avatar blocking, scene props, music, and Eternal Echo crystal in Studio.
- [ ] Test camera cleanup on respawn, disconnect, skip, and mobile.
- [x] Implement the TextService-filtered Summit Memory Billboard with one note per player, cross-server persistence, owner edit/delete, and platform-required text filtering.
- [ ] Test TextService filtering, cross-server note visibility, edit/delete races, and DataStore failures in staging.

## Phase 4 — Regional rankings
- [x] Voluntary region IDs and server allowlist.
- [x] Region preference persistence and transition-recovery code prepared.
- [x] Regional OrderedDataStore entries are treated as derived projections and checked against authoritative membership.
- [x] Keep region selection UI out of scope; Roblox matchmaking selects region. Existing RegionService data remains available for regional boards if retained.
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
- [x] Implement the server-validated Aura Sanctuary interaction that opens the existing Aura Wardrobe.
- [ ] Build and tag the physical Aura Sanctuary in Base Camp; Studio-test prompt reach and mobile interaction.
- [ ] Verify all six AuraZone volumes and exact ZoneName attributes in Studio; Base Camp remains the default zone.
- [ ] Studio-test purchases, DataStore recovery, respawn/rejoin, multiplayer visibility, and low-end Android performance.
- [x] Implement server-verified VIP nameplate and lounge entrance access; VIP remains cosmetic/social only.
- [ ] Configure the VIP Game Pass ID, build the tagged lounge/spawn in Studio, and test purchase refresh/access denial.
- [x] Implement free Windrunner Boots in every player inventory; +10% WalkSpeed while equipped, no cooldown, no shoe mesh, foot wind trails, and server-side toggle.
- [x] Gate personal-best eligibility on the +10% Windrunner Boots baseline; disabling boots after timing begins invalidates that run.
- [ ] Studio-test Tool activation, R6/R15 foot trails, speed fairness, and PB rejection after mid-run disable.
- [x] Approve the separate Rewarded Ad Aura identity: **Thunderstorm**, blue-white electricity around the full avatar, permanent cosmetic-only, outside the 24-Aura catalog.
- [x] Keep its receipt handler dormant and IDs empty. No ad presentation/access flow is enabled.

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
- [x] Implement idempotent server gameplay handlers for Revive and Trail Hint; product IDs remain disabled until crash/rejoin tests pass.
- [x] Integrate Revive with the safe-checkpoint character respawn pipeline and Trail Hint with mystery-only clue points; Studio testing remains pending.
- [x] Select and approve Thunderstorm as the separate Rewarded Ad Aura identity.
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
- [x] Reconcile default profile join fencing count: 7 player-store fences plus lease acquisition when donation products are disabled; 24 store fences plus lease acquisition when donation products are enabled.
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


## Phase 8 — Social interaction and living world (new offline implementation branch)
- [x] Server-authoritative social emote catalog with 20 free emote slots across five approved categories; Roblox native emotes remain available.
- [x] Group Emote session logic with a six-player cap, invitations, acceptance, proximity validation, and member cleanup.
- [x] Nearby High Five, Handshake, Wave, Fist Bump, and Friendly Greeting request/accept flow.
- [x] Mobile-friendly Emotes / Interact / Group UI and consent prompts.
- [x] Base Camp informational NPC prompts for Mountain Keeper, Mountain Guide, Equipment Manager, and Camp Caretaker; no questlines or schedules.
- [x] Social Hub activity prompts for campfire, guitar, seating, and photo spots.
- [x] Ambient wildlife server behavior with zone/time/weather activation, wandering, and pause near players; no animal interaction or rewards.
- [x] Server world clock, per-zone weather state, gradual client weather transitions, and wind attributes.
- [x] Client foliage sway limited to tagged non-collidable parts; obstacle physics are not changed.
- [x] Zone/weather/time/cue-aware audio routing, separate volume groups, Low/Medium/High optional audio layers, and saved player audio preferences inside the existing session-fenced profile.
- [x] SummitApproach, LonelySoul, Discovery, and obstacle music cue plumbing.
- [ ] Upload/configure 20 original emote animations and paired interaction animations; current IDs are zero placeholders.
- [ ] Add and tune tagged NPC models, campfire/guitar props, seats, photo spots, wildlife models, weather emitters, foliage, and original audio assets in Studio.
- [ ] Validate animation replication, prompt consent, wildlife pathfinding, audio crossfades, weather transitions, wind visuals, mobile UI, and low-end device performance in Studio.

## Phase 9 — Multiplayer, announcements, and seasonal events
- [x] Public Server Browser backend using MemoryStore presence records, stale-entry expiry, server revalidation, and TeleportService join.
- [x] Creator-authorized cross-server announcements with TextService filtering and all/public/specific-server targets.
- [x] Durable scheduled announcements with expiring claims and at-least-once delivery semantics.
- [x] Durable global Live Event state and Starting Soon / Started / Ending Soon / Ended milestones.
- [x] Creator-only announcement/event controls and non-blocking client notification banner.
- [x] Public Server Browser mobile UI; private server codes are never listed.
- [ ] Set actual server maximum to 20 in Creator Dashboard/Studio and test 20-player capacity.
- [ ] Set Private Server price to zero in Creator Dashboard if the platform setting permits it; test Roblox-native Join Friend and private access controls.
- [ ] Configure trusted AdminUserIds for group-owned experiences; user-owned experiences authorize the immutable Creator UserId automatically.
- [ ] Test MessagingService, DataStore schedule claims, MemoryStore expiry, TeleportService, and announcements across multiple public/private servers.
- [ ] Build seasonal Base Camp decorations and grant the approved free, permanent, equal-status cosmetics for Winter, Summer, Anniversary, Spring, and Autumn.
- [x] Keep region selection out of the UI; Roblox matchmaking selects region.
- [x] Keep custom Party System, custom Player Profile, custom Friend System, Event Journal, seasonal mini-games, and NPC questlines out of scope.



## Phase 10 — Remaining approved player systems
- [x] Implement the six-region Memory Journal viewer for Memory Fragments and The Lonely Soul epilogue status.
- [x] Implement the data-driven Mystery Journal registry for all six zones and six approved mystery categories. Story Memory Fragment collection remains a separate story progression system.
- [x] Add per-zone/overall progress, locked black silhouettes with question marks, discovered name/description/illustration reveal, persistent discoveries, and the sole 100% Master of Mysteries title reward.
- [ ] Author final mystery entries, descriptions, illustrations, trigger placements, and verify discovery/reveal animation in Studio.
- [x] Implement exactly 18 server-authoritative achievements in the approved structure: six Exploration, six Climbing Progress, three Lonely Soul & Lore, two Mystery Journal, and one Summit Completion.
- [x] Implement persistent earned-title collection with locked/unlocked requirements, one equipped title, hide-title option, and server-side ownership validation. Master of Mysteries is a separate permanent title-only reward for 100% Mystery Journal completion.
- [x] Implement core responsive HUD with checkpoint, Summit progress, current zone, speedrun timer, Memory Journal entry point, inactivity auto-hide, and explicit Hide UI mode.
- [x] Add Achievement/Tracker navigation to the main HUD and connect it to the Title Collection panel.
- [x] Add a read-only Inventory panel for server-published Revive and Trail Hint balances, with a main HUD entry point.
- [ ] Validate inventory display, attribute replication timing, and mobile layout in Studio.
- [x] Implement base Photo Mode with Character Focus/Free Scenery, orbit/tilt/zoom, and local Natural/Warm/Dreamy/Monochrome filters.
- [ ] Add pose/expression controls and further local visual adjustments after approved animation assets and Studio review.
- [x] Integrate Roblox CaptureService screenshot capture/save and a local Roblox Captures gallery browser; do not assume arbitrary local filesystem access from game scripts.
- [ ] Validate CaptureService permissions, screenshot preview, gallery browsing, and device compatibility in Studio.
- [x] Implement the TextService-filtered Summit Memory Billboard: one note per player, cross-server persistence, owner edit/delete, and platform-required filtering.
- [x] Connect Trail Hint inventory to a server-authoritative 10-minute mystery-only clue handler with target-bound pending-effect recovery.
- [x] Implement Revive's server-authoritative safe-checkpoint respawn handler with durable pending-effect recovery.
- [ ] Validate the automatic-respawn race, checkpoint restoration, and crash/rejoin idempotency in Studio/staging.
- [x] Implement the global Top 100 speedrun leaderboard source projection and physical board; preserve the +10% Windrunner Boots baseline and reject partial-checkpoint/rejoined runs.
- [ ] Enable ranked writes/display only after server-side route-integrity validation passes in staging.
- [x] Keep region selection UI out of scope; Roblox matchmaking selects region.
- [x] Implement VIP nameplate and server-verified lounge entry; Game Pass ID and physical lounge remain Studio configuration.
- [x] Implement Aura Sanctuary prompt integration with the existing Aura Wardrobe; physical sanctuary build remains Studio work.
- [ ] Build donation kiosks and anonymous donor display/privacy UX; configure Developer Product IDs and board placement in Studio.
- [ ] Implement Seasonal Base Camp decoration and free permanent equal-status cosmetic reward grants for Winter, Summer, Anniversary, Spring, and Autumn.
- [ ] Complete the final world art, obstacle timing/landing geometry, and first-clear timing playtests.

## Updated offline implementation status
- This branch is stacked on PR #16 and contains offline source foundations for the approved social, atmosphere, multiplayer, and live-event systems.
- Zero animation/audio/particle IDs are fabricated. Features requiring original uploaded assets remain disabled or present only as prompt/state scaffolds until Studio assets are configured.
- Audio preferences are stored inside the existing PlayerProfiles record; no additional player DataStore or join fence was introduced.
- Public Server Browser only lists public instances. Roblox-native private servers remain outside the custom directory.
- Roblox controls reconnection while disconnected. Saved checkpoint/profile recovery handles the player's state after a successful rejoin; Lua cannot execute on a disconnected client.
- The new branch must remain a draft until CI and code audit pass, then remain unmerged until Studio runtime gates pass.



## Achievement and title implementation update
- Added an 18-entry achievement registry with title rewards and server-derived progress.
- Added fenced profile fields `Achievements`, `OwnedTitles`, and `EquippedTitle`; existing profiles migrate through safe defaults without a separate DataStore.
- Added a responsive title collection panel and server-validated equip/hide requests.
- Mystery Journal-specific completion achievements are intentionally not granted until the full mystery registry exists; current six Memory Fragment achievements are separate.


## Revive implementation update
- Added a server-controlled 3.5-second post-death request window. The client cannot request a revive while alive or after the window expires.
- Inventory consumption is atomic and creates a durable pending-effect record. Character reload is handled by Roblox, and the existing CheckpointService restores the last saved checkpoint.
- The item is acknowledged only after the new character is alive and checkpoint data is ready. Pending effects are reconciled on rejoin.
- The revive product allowlist remains empty until staging confirms the death/automatic-respawn race and recovery behavior.


## Mystery Journal implementation update
- Added `MysteryDiscoveryService.lua` with the six approved categories and six exact mountain zones.
- Mystery counts are data-driven from tagged world entries; no provisional count per zone is hardcoded.
- Each entry's name, description, and illustration are stored under ServerStorage and are not sent to clients before discovery.
- Added proximity and prompt-based discovery modes, persistent per-player records in the existing PlayerProfiles store, zone/overall percentages, and a separate Mystery Journal UI.
- Added the permanent `Master of Mysteries` title grant at 100% across all registered mysteries. No category badges or gameplay rewards are granted.
- World entries and original illustration assets remain to be authored/configured in Studio.


## Inventory panel implementation update
- Added `Inventory.client.lua` to display Revive and Trail Hint counts from server-published attributes.
- Added the Inventory button to the main HUD and connected it through a local BindableEvent.
- The panel is intentionally read-only. Existing contextual Revive and Trail Hint handlers remain the only item-use paths; no purchase or inventory mutation UI was introduced.
- Missing attributes show a loading/unavailable marker, not a zero balance.
- Install the new LocalScript in StarterPlayerScripts and validate on touch/mobile in Studio.
