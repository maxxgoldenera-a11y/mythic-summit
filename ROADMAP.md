# Roadmap & Delivery Status

Status: **development kit only**. "Code prepared" means committed, not Roblox-engine tested. "Studio required" means map assembly, asset setup, or live validation remains.

## Locked experience target
- Six zones; Dreamy Cinematic visual direction; Extreme but fair difficulty.
- Base Camp plus 18 sequential checkpoint milestones.
- First-clear target: approximately 45–60 minutes; design target, not measured.
- Solo story: The Last Light. Duo story: Two Souls, One Horizon. Both connect to Eternal Echo.
- Summit Memory Billboard for moderated player memories.
- Android, PC, and console; low-end mobile performance is a release requirement.

## Pre-Studio integration gate
- [x] Cross-service player-data risk audit documented in `docs/pre-studio-integration-audit.md`.
- [ ] Implement one shared cross-server session lease covering Player Profile, Checkpoints, Aura, and Memory Fragments.
- [ ] Integrate session acquisition, renewal, mutation guards, save/flush registration, and token-checked release across all player-scoped services.
- [ ] Add an idempotent summit-run receipt and recovery state machine across summit award and checkpoint reset.
- [ ] Validate two-server contention, lease expiry/takeover, renewal outage, stale release, shutdown flush, and summit-award failure recovery in a private test universe.

## Phase 1 — Mountain route
- [x] 18 checkpoint IDs, labels, ordered progression, session respawn code prepared.
- [ ] Build Base Camp and six 3D zones in Studio.
- [ ] Place exactly 18 checkpoint parts tagged Checkpoint with CheckpointId 1–18.
- [ ] Verify respawn, checkpoint order, touch controls, and route readability.
- [ ] Tune obstacles using real playtests.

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

## Phase 5 — Cosmetic passes
- [x] Server ownership verification scaffold and VIP/Radio/Aura config slots.
- [ ] Configure actual Game Pass IDs in Creator Dashboard.
- [ ] Implement VIP nameplate/lounge and Aura selection. (Radio gamepass has been removed from the current design.)
- [ ] Profile Android performance and entitlement refresh.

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
