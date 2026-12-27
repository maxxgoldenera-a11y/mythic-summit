# Roadmap & Delivery Status

Status legend: **Code prepared** means committed to GitHub but not engine-tested. **Studio required** means it must be assembled or verified in Roblox Studio / Creator Dashboard.

## Phase 1 — Vertical slice
- [ ] Base Camp — Studio required
- [ ] Forest Trail — Studio required
- [ ] Fallen Timber — Studio required
- [ ] River Crossing — Studio required
- [ ] Cliffside Path — Studio required
- [x] Checkpoint service scaffold — code prepared; session-only
- [ ] Build and touch-control playtest — Studio required

## Phase 2 — Core progression
- [x] Persistent player profile and summit statistics — code prepared
- [x] Server-side summit award pipeline — code prepared; touch trigger only, anti-cheat incomplete
- [x] Session checkpoint tracking and respawn — code prepared; requires Studio integration and testing
- [ ] Cross-server profile session locking — required before public launch
- [ ] Summit badge — requires badge ID and Studio/Creator Dashboard setup
- [ ] Skippable local summit cinematic — client implementation and Studio testing required

## Phase 3 — Global rankings
- [x] Top Summits OrderedDataStore — code prepared
- [x] Physical Top Summits board generator — code prepared
- [ ] Top Speedrun — intentionally deferred until route validation and timing rules are implemented
- [ ] DataStore failure/retry and multiplayer load testing — Studio required

## Phase 4 — Voluntary regional rankings
- [x] Curated region IDs: Indonesia, Jawa Barat, Bandung, DKI Jakarta, Jawa Timur, Surabaya, Global
- [x] Voluntary region persistence and server-side allowlist validation
- [x] Region-change cooldown (30 days)
- [x] Regional summit OrderedDataStore indexes
- [ ] Region selection UI and regional physical boards — client/Studio integration required
- [ ] Verify public-region disclosure and hidden/global-only UX — Studio required

## Phase 5 — Cosmetic monetization
- [x] Server-side Game Pass ownership verification scaffold
- [x] VIP / Radio / Aura pass configuration slots
- [ ] Configure real Game Pass IDs in Creator Dashboard
- [ ] VIP nameplate/lounge behavior — requires UI/world integration
- [ ] Radio UI and curated audio assets — requires approved asset IDs and client UI
- [ ] Aura selection/effects — requires client/world integration and mobile profiling

## Phase 6 — Social and donations
- [x] Developer Product receipt handler scaffold
- [x] Per-user receipt idempotency ledger and donor totals
- [ ] Configure Developer Product IDs and values in Creator Dashboard
- [ ] Weekly donor ranking (lifetime total foundation exists; weekly ledger not yet implemented)
- [ ] Anonymous donor display preference and donor board UI
- [ ] Base Camp purchase/donation kiosks — Studio required

## Release gate
The repository is a development kit, not a published playable experience. None of the Luau modules are confirmed engine-tested. Before public launch:
1. Install all modules under ServerScriptService and run the Bootstrap script.
2. Enable API Services only in a private test place first.
3. Configure pass/product/badge IDs; keep server config authoritative.
4. Build the six zones and tagged checkpoint/summit/board parts.
5. Test solo, multiple clients, mobile touch, respawn, DataStore outages, purchase retries, and exploit attempts.
6. Add profile session locking and stronger route/movement validation before competitive rankings.
