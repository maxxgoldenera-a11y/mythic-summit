# MYTHIC SUMMIT — Roblox Studio / Staging Validation Checklist

## Current validation policy — platformer traversal

MYTHIC SUMMIT is a platformer. PathfindingService is an optional NPC-navigation diagnostic and is not a player-route acceptance gate. Record every NoPath result and its count as **ACCEPTED / PASS — NOT APPLICABLE** for map acceptance. Preserve the raw Success/NoPath results and configuration in diagnostic records. Do not modify terrain, platforms, obstacles, checkpoints, or production settings solely to eliminate NoPath.

Map validation prioritizes collision and CanCollide, route geometry, reachability using player movement, moving-platform behavior, checkpoints and respawn, a continuous Base Camp-to-Celestial Summit climb, and Summit Award with no duplicate award. Use the live position of moving platforms such as FairLanding_3 for any supplemental steering diagnostic. An automated steering failure alone does not establish a map defect. Change map or gameplay only after a real defect is demonstrated and changes are authorized.

Human-controlled continuous traversal remains **NOT TESTED** until a human completes it. Automated steering is supplemental evidence only. Earlier reports below retain their original observations and labels as historical records; this policy supersedes any earlier interpretation of NoPath as a map failure.

This checklist is the runtime gate for PR #17. Source-level review and Luau syntax CI do not replace these tests. Mark a test PASS only after observing the result in a published private staging place with the required Roblox services enabled.

## 1. Place and hierarchy readiness

- [ ] Install every documented server Script/ModuleScript into the specified ServerScriptService hierarchy.
- [ ] Install every documented client LocalScript into StarterPlayerScripts or the exact documented GUI container.
- [ ] Confirm Bootstrap.server.lua starts without missing-module, duplicate-remote, or initialization-order errors.
- [ ] Confirm required RemoteEvents/RemoteFunctions are created once and clients can find them.
- [ ] Confirm all required CollectionService tags and attributes are present on the intended world instances.
- [ ] Confirm ServerStorage-only mystery/hint content is not replicated to clients.
- [ ] Confirm all required original animation, audio, image, and product asset IDs are configured and permitted.

## 2. Profile, DataStore, and session fencing

- [ ] Join with a new account; verify a default profile loads and all readiness attributes transition correctly.
- [ ] Rejoin with existing data; verify Summits, BestTimeMs, checkpoints, audio settings, achievements, titles, mystery discoveries, and inventory persist.
- [ ] Join the same account across two servers during a controlled test; verify the older session cannot overwrite the newer session.
- [ ] Simulate DataStore throttling/failure during load and save; verify the player is not marked ready with incomplete data and retry/leave behavior is safe.
- [ ] Test autosave, PlayerRemoving flush, BindToClose flush, and server shutdown under multiple active players.
- [ ] Verify schema-v1 profiles with absent optional fields load without data loss.
- [ ] Verify no service bypasses ProfileSessionCoordinator for profile mutations.

## 3. Core climbing and checkpoint progression

- [ ] Test all 18 checkpoints in order, including touch debounce and repeated contact.
- [ ] Attempt out-of-order, distant, and invalid checkpoint activation; verify server rejects it.
- [ ] Die and respawn at each representative checkpoint; verify the durable checkpoint is restored.
- [ ] Test checkpoint save failure and rejoin recovery.
- [ ] Complete the summit once; verify one Summit award and one durable expedition receipt.
- [ ] Repeat/replay the same expedition receipt; verify no duplicate Summit award.
- [ ] Test obstacle motion and collision behavior with multiple players and on mobile controls.

## 4. Speedrun and leaderboard integrity

- [ ] Verify personal-best timing is measured from server-observed expedition state, not client-submitted time.
- [ ] Attempt remote spam, invalid route order, teleporting, and checkpoint skipping; verify ranked writes remain disabled until route-integrity validation passes.
- [ ] Confirm legitimate personal bests persist and stale/invalid values do not overwrite better records.
- [ ] Verify Global Top Summits and Regional boards render with empty, populated, and partially unavailable data.
- [ ] Simulate OrderedDataStore read/write failure and throttling; verify boards fail gracefully.
- [ ] Confirm regional rows are filtered against the authoritative current region record.

## 5. Achievements, titles, and Mystery Journals

- [ ] Verify the exact 18 achievement definitions and their approved category/threshold mapping.
- [ ] Unlock each achievement condition; verify one-time persistence and no gameplay-stat advantage.
- [ ] Equip/hide titles; verify ownership is server-validated and overhead display replicates correctly.
- [ ] Verify the six Lonely Soul Memory fragments, expression/audio beats, and epilogue sequence.
- [ ] Register every Mystery Journal entry using the approved six zones and six categories.
- [ ] For each mystery, test both supported modes: Proximity and Interact. Interact entries must have a ProximityPrompt.
- [ ] Verify Proximity triggers are anchored, invisible, non-collidable, and touch-enabled as required.
- [ ] Verify undiscovered entries reveal no name, description, or illustration identifier to the client.
- [ ] Discover entries, rejoin, and verify permanent per-entry and per-zone progress.
- [ ] Complete all registered mysteries; verify Master of Mysteries is granted only at true 100% overall completion.
- [ ] Confirm an empty/incomplete registry cannot award the title.

## 6. Social interactions and world experience

- [ ] Verify all 20 emote catalog entries and approved animation assets load; unavailable assets show a safe notice.
- [ ] Test Group Emote with 1–6 players, full group, leave, host leave, invitation expiry, and player disconnect.
- [ ] Test nearby interaction request, explicit accept/decline, distance changes, concurrent requests, and disconnect.
- [ ] Confirm no interaction animation starts without recipient consent.
- [ ] Verify Base Camp NPC information prompts and Social Hub activities.
- [ ] Verify day/night, zone weather, wind visuals, wildlife, ambient audio, and sound settings across zones.
- [ ] Test low-end mobile frame rate and memory with all world effects active.

## 7. Consumables, Revive, and Trail Hint

- [ ] Configure staging Developer Product IDs only; verify each product routes to exactly one intended receipt handler.
- [ ] Replay receipts and simulate receipt delivery before profile readiness; verify idempotency and NotProcessedYet behavior.
- [ ] Verify Inventory panel shows unavailable/loading distinctly from a zero balance.
- [ ] Verify Revive only appears during the approved post-death window and consumes exactly one available inventory item.
- [ ] Test automatic character reload, checkpoint restoration, slow checkpoint readiness, failed character load, crash, and rejoin recovery.
- [ ] Verify pending Revive effects are acknowledged only after safe checkpoint recovery is confirmed.
- [ ] Verify Trail Hint can only be used near a registered mystery hint and never points to route shortcuts/checkpoints.
- [ ] Verify Trail Hint lasts the approved 10 minutes and pending effects recover safely after rejoin.

## 8. Global events and public server browser

- [ ] Test public server heartbeat, expiry, player-count changes, and removal after shutdown.
- [ ] Verify private/reserved servers never appear in the public directory.
- [ ] Test stale/malformed server entries and invalid join requests; verify no unsafe teleport occurs.
- [ ] Test TeleportService failure and retry UX.
- [ ] Test admin authorization with creator, allowlisted admin, and ordinary player accounts.
- [ ] Verify TextService filtering for all player-visible announcements.
- [ ] Test immediate announcements, scheduled announcements, exact-server targeting, and schedule lease expiry across multiple servers.
- [ ] Test Live Event start/end state, milestone claims, simultaneous polling servers, and client deduplication.
- [ ] Verify MessagingService failures are handled as best-effort and durable state is re-read correctly.

## 9. Monetization, donor hall, and VIP

- [ ] Configure approved Game Pass and Developer Product IDs in staging.
- [ ] Verify receipt ownership and idempotency for donation, consumables, and aura/story rewards.
- [ ] Verify actual Robux paid is the source for donation totals.
- [ ] Verify Top 3 Donor Hall of Fame uses real Roblox avatars and does not expose unapproved personal information.
- [ ] Verify VIP lounge access is checked server-side and cannot be granted by client attribute changes.
- [ ] Verify Aura purchase/equip/effects and Sanctuary access under reconnect and failed purchase cases.

## 10. Photo Mode, UI, and device compatibility

- [ ] Verify Photo Mode/CaptureService permissions and gallery behavior in a published place.
- [ ] Verify Summit Memory Billboard and image moderation/asset permissions.
- [ ] Test all panels and buttons at phone portrait, phone landscape, tablet, and desktop aspect ratios.
- [ ] Test touch targets, scrolling, text truncation, safe areas, and overlapping HUD panels.
- [ ] Verify Memories, Mysteries, Achievements, Inventory, and all existing navigation open the intended panel.
- [ ] Verify audio sliders/settings persist and apply independently to the correct sound groups.
- [ ] Test reconnect, respawn, and GUI recreation without duplicate event connections or stale panels.

## 11. Release gate

- [ ] All source-level Luau syntax workflows pass for the final PR head.
- [ ] All critical and high-severity runtime tests pass in staging.
- [ ] No unresolved data-loss, duplicate-receipt, session-fencing, exploit, or leaderboard-integrity defect remains.
- [ ] Required world assets, tags, placements, and product IDs are configured.
- [ ] Performance is acceptable on supported low-end mobile devices.
- [ ] Parent dependency PRs are deliberately integrated and reviewed.
- [ ] Final release candidate is tested from a clean published build.

**Current status:** Local observations are recorded below. The staging and release gates remain open.


## Local unpublished Studio run — 2026-12-30

These observations apply to the saved local Place using the in-memory adapter. The staging gates above remain open.

- PASS — Bootstrap and remotes initialized locally. HUD Show/Hide and inventory responded. Desktop and iPhone landscape HUD layouts were inspected.
- PASS — All 18 checkpoints activated sequentially, rejected an out-of-order touch, reported Saved, and restored the respawn position with controlled positioning. Checkpoint 18 was retested after moving it to the summit surface.
- PASS — Each zone had successful controlled physical segment traversal. Starting positions and movement/jumps were assisted; this was not one continuous unaided climb.
- FAIL — Default PathfindingService returned NoPath for 9 of 18 segments in the final local run.
- BLOCKED — Cloud DataStore persistence and MemoryStore require a published staging experience. The local adapter does not exercise cloud persistence.
- NOT TESTED — Continuous unaided traversal, multiplayer, cross-server persistence, purchases, and economy.

The generator contains the 85 connection steps and checkpoint 18 surface correction. It disables the template spawn if present. Do not rerun it over the saved runtime reference without preserving any additional world work.

## Pathfinding and continuous traversal follow-up — 2026-12-30

- [x] Local continuous traversal with normal W input and Humanoid jumps, guided by an automated camera controller. All 18 checkpoint attributes were observed in order and one Summit was recorded.
- [x] Separate local respawn at checkpoint 3 restored the checkpoint position.
- [x] Run `studio/AuditPathfinding.lua` during local Play. Review [per-segment results](pathfinding-traversal-audit.md).
- [ ] Verify a fully human-controlled climb.
- [x] Visually inspect the Studio navigation mesh overlay at all 18 segments in Edit mode.
- [ ] Validate multiplayer and cloud persistence in an authorized staging experience.

Pathfinding still returns NoPath for some agent configurations. No original obstacles, difficulty settings, or world geometry were changed.

## Final verification status

- PASS — Navigation mesh overlay inspected at all 18 segments. No obstacle or difficulty changes were made.
- PASS — 67 Luau files compiled, 3 offline tests passed, and 120 direct sibling-module references resolved.
- NOT TESTED — Fully human-controlled continuous traversal and dedicated security assessment.
- BLOCKED — Cloud persistence requires an authorized staging experience. Multiplayer and other staging-dependent checks remain open.

Keep the release gate open until the outstanding checks are completed. PR #17 remains a draft.

## Final regression follow-up

- [x] Compile 67 Luau files and run the 3 existing offline tests.
- [x] Resolve 120 direct sibling-module references in the source tree.
- [x] Repeat the read-only pathfinding audit across 18 segments. See [results](pathfinding-traversal-audit.md).
- [ ] Repeat a successful continuous climb and Summit award. Three automated attempts stopped at segments 7, 5 and 4 in this follow-up.
- [ ] Perform a human-controlled climb.
- [ ] Complete the dedicated security assessment.
- [ ] Validate cloud persistence and multiplayer in an authorized staging experience.

## Gameplay regression follow-up

- [x] Recompile all 67 Luau files and run the 3 offline tests.
- [x] Resolve 120 direct sibling-module references.
- [x] Repeat local assisted traversal through all 18 checkpoints and observe one Summit.
- [x] Repeat the read-only pathfinding audit. Default NoPath occurred on 10/18 segments.
- [ ] Verify a human-only climb and staging-dependent behavior.

## Current map acceptance checklist

- [x] Record raw pathfinding diagnostics. Latest default result was 11 Success and 7 NoPath out of 18; NoPath is ACCEPTED / PASS — NOT APPLICABLE for map acceptance.
- [x] Record the moving-platform observation for FairLanding_3; use its live position in supplemental diagnostics.
- [ ] Verify player reachability, collision, geometry and moving-platform behavior through human play.
- [ ] Complete a continuous human-controlled Base Camp-to-Summit climb. Status remains NOT TESTED.
- [ ] Keep staging-dependent cloud persistence and multiplayer checks open until tested in an authorized staging place.
