# Roadmap & Delivery Status

Status: **development kit only**. "Code prepared" means committed, not Roblox-engine tested. "Studio required" means map assembly, asset setup, or live validation remains.

## Locked experience target
- Six zones; Dreamy Cinematic visual direction; Extreme but fair difficulty.
- Base Camp plus 18 sequential checkpoint milestones.
- First-clear target: approximately 45–60 minutes; design target, not measured.
- Solo story: The Last Light. Duo story: Two Souls, One Horizon. Both connect to Eternal Echo.
- Summit Memory Billboard for moderated player memories.
- Android, PC, and console; low-end mobile performance is a release requirement.

## Phase 1 — Mountain route
- [x] 18 checkpoint IDs, labels, ordered progression, session respawn code prepared.
- [x] Zone-specific strange-but-fair obstacle concept specification in `docs/zone-obstacle-concepts.md`.
- [x] Optional Trail Items policy and Windrunner Boots concept in `docs/trail-items.md` (design only; no item code).
- [ ] Build Base Camp and six 3D zones in Studio.
- [ ] Place exactly 18 checkpoint parts tagged Checkpoint with CheckpointId 1–18.
- [ ] Verify respawn, checkpoint order, touch controls, and route readability.
- [ ] Tune obstacles using real playtests.
- [ ] Implement Windrunner Boots only after movement, checkpoint integrity, leaderboard fairness, and mobile tests pass.

## Phase 2 — Progression and summit
- [x] Player profile and summit award starter.
- [x] Global Top Summits and physical board starter.
- [x] Summit story requires a recent server-awarded summit; Duo requires both recent awards, proximity, and acceptance (Studio test pending).
- [ ] Cross-server profile session locking before public launch.
- [ ] Persistent checkpoint progression before public launch.
- [ ] Route-completion validation and anti-teleport checks before competitive ranking.
- [ ] Summit badge and measured best-time pipeline.

## Phase 3 — Summit story
- [x] Server-controlled Solo/Duo story selection scaffold.
- [x] Duo invitation requires acceptance from both players.
- [x] Local camera, subtitle, skip, and atmosphere prototype.
- [ ] Final camera staging, avatar blocking, scene props, music, Eternal Echo crystal in Studio.
- [ ] Test camera cleanup on respawn, disconnect, and mobile skip.
- [ ] Integrate moderated Summit Memory Billboard and reporting.

## Phase 4 — Regional rankings
- [x] Voluntary broad region IDs and server allowlist scaffold.
- [x] Region-change cooldown and regional summit index scaffold.
- [ ] Region selection UI, privacy disclosure, hide-region option, and physical boards.
- [ ] Test cross-server ranking consistency.

## Phase 5 — Cosmetic passes and Aura
- [x] Server-side Game Pass ownership verification foundation.
- [x] 24-Aura catalog: 12 Free, 8 Premium, 4 Mythic.
- [x] Hybrid ownership model and server-verified pass entitlement checks.
- [x] Persistent free-Aura inventory and equipped selection.
- [x] Adaptive Aura states: Idle, Movement, Jump, Landing.
- [x] Six-zone environmental intensity bridge; map volume parts still need tagging in Studio.
- [x] Full Visibility through server-created replicated effects.
- [x] Touch-friendly wardrobe, local preview, and per-viewer quality controls.
- [ ] Configure real Premium and Mythic Game Pass IDs in Creator Dashboard.
- [ ] Build the physical Aura Sanctuary in Base Camp.
- [ ] Place and tag the seven AuraZone volumes with their exact ZoneName attributes.
- [ ] Connect Beyond the Summit reward to a server-verified story completion.
- [ ] Studio-test purchases, DataStore recovery, respawn/rejoin, and multi-player visibility.
- [ ] Profile Android performance with several simultaneous Mythic Auras.
- [ ] Implement VIP nameplate/lounge.

## Phase 6 — Donations and community
- [x] Developer Product receipt/idempotency starter and lifetime donor total.
- [ ] Configure real product IDs and confirmed Robux values.
- [ ] Weekly donor ranking, anonymous display, donor board, and kiosks.
- [ ] Add rate limits, moderation, and privacy UX for public content.
- [ ] Design and implement Community Expedition after party and multiplayer foundations are stable.

## Release gate
No code here is confirmed Roblox Studio engine-tested. Before public launch:
1. Assemble the map and tagged parts in a private test experience.
2. Install server modules and client LocalScript in documented locations.
3. Enable API Services only in private test; configure pass/product/badge IDs.
4. Test solo, two-client Duo, all 18 checkpoints, respawns, DataStore failures, purchases, and mobile controls.
5. Implement session locking, persistent checkpoints, route validation, content moderation, and recovery handling.
6. Profile low-end Android and target PC before publishing.
