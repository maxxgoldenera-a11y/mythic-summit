# Current Pre-Studio Source Audit

Date: 2026-12-29  
Scope: Aura, Memory Fragment story reward, profile/checkpoint persistence, Developer Product receipts, and client/server boundaries.  
Target branch: `feat/data-recovery-shutdown-hardening` (stacked on the donation-receipt branch).

## Current source architecture

- PlayerProfiles, Checkpoints, AuraProfiles, MemoryFragments, Regions, and ConsumableInventory are fenced on every join. The 17 v2 donation receipt shard/index keys are additionally fenced only when at least one donation product is enabled.
- ProfileSessionLease renews cross-server ownership and stops renewal when the coordinator abandons a failed flush.
- The coordinator owns PlayerRemoving/BindToClose flush orchestration; service-level duplicate shutdown callbacks have been removed.
- Checkpoint progression is persistent, sequential, and tied to an ExpeditionId. Summit award receipts prevent duplicate awards after interrupted reset. Checkpoint state and run timing are scoped to the active SessionGeneration.
- Aura ownership/equip state is persisted under the active session generation. Free unlocks derive from lifetime Summit progress; Premium/Mythic entitlements are checked server-side. Aura saves and cleanup are bound to the exact Player instance/generation.
- Memory Fragments are server-authoritative and persistent. The epilogue completion record is saved before Beyond the Summit is granted; the next session can repair an interrupted Aura grant. Memory Fragment writes and busy locks are generation-scoped and reject stale Player instances.
- Developer Product receipts use one centralized router. Donation totals remain isolated from consumable purchases and cosmetic Aura rewards.
- First Summit badge awarding is server-only and recovery-aware; the badge ID is zero by default and no badge requests occur until it is configured.
- Consumable grants and spends are atomic. Spend results distinguish a new spend from an idempotent replay.
- Rewarded Ad Aura receipt handling is present but dormant until the Aura identity and Developer Product ID are configured.

## Changes applied in the current off-Studio audit

- Consumable `Consume` now atomically records a pending-effect intent with each first spend. `GetPendingEffects` supports recovery after rejoin, and `CompleteEffect` acknowledges an idempotently applied action.
- Gameplay action handlers remain unimplemented; a crash after effect application but before acknowledgment can replay the pending action, so Revive and Trail Hint must converge to the same state when applied more than once.
- Global leaderboard pending values are monotonic, preventing stale lower totals from replacing higher queued totals.
- Fresh Base Camp runs now start a server-observed timer after deliberate movement; the resulting personal best is stored atomically with the Summit receipt. Partial-checkpoint rejoins do not submit timed records.
- Donor Hall of Fame recovery branch now preserves the full Top 100 board, Top 3 avatar podiums, asynchronous name resolution, and board cleanup lifecycle.
- Updated roadmap and game-design documentation to reflect current source behavior and exact checkpoint names.

## Remaining off-Studio blockers

1. **Consumable effect recovery:** the inventory now atomically records pending effects and exposes recovery/completion APIs. Revive and Trail Hint are not connected to gameplay yet; implement idempotent server action handlers and test crash-before/after-effect recovery before enabling either product.
2. **Rewarded Ad Aura:** keep the receipt handler dormant and IDs empty; no ad presentation/access flow is part of this development pass.
3. **Luau static analysis:** pinned Luau syntax compilation passed on source commit `47edc359b54603b644341b0de9419f1f42561d31` (run #52463742560), including the personal-best, generation-scoped cache, and First Summit badge changes. It checks parsing only; a Roblox-aware type analyzer is still needed.
4. **Client/server contract audit:** completed as a static review. Aura, Region, Summit Story, Memory Fragment, checkpoint, and receipt paths retain server-side validation; the client only requests presentation/equipment actions. Runtime abuse and network behavior still require Studio tests.
5. **Configuration:** all Game Pass and Developer Product IDs remain placeholders/empty. Do not expose purchase paths until IDs and staging receipts are verified.
6. **World integration:** the greybox generator and server tags are prepared, but final map assembly, six AuraZone volumes, checkpoint placement, prompts, board placement, and collision tuning require Studio.
7. **Performance:** server-created Aura effects replicate to all players; profile low-end Android and multi-player effect load in Studio.

## Manual Studio/staging test matrix

- Fresh player, returning player, concurrent login from two servers, lease takeover, and stale-session write rejection.
- DataStore outage during load, grant, spend, flush, checkpoint save, and summit reset.
- 1/5/10/20 concurrent joins and request-budget monitoring; with donation products disabled, a clean join fences 6 player-store keys plus the lease acquisition. If any donation product is enabled, 17 additional receipt keys are fenced (23 store keys plus lease acquisition).
- Rapid equip/unequip during autosave; Aura rejoin; story reward repair after an interrupted grant.
- Two clients: Full Visibility, per-viewer quality controls, zone intensity, respawn cleanup, and multiple Mythic Auras.
- Six Memory Fragment prompts, duplicate collection, missing-fragment epilogue rejection, persisted epilogue, and Beyond the Summit entitlement.
- Duplicate Developer Product receipt, concurrent cross-server receipt, retry after inventory grant but before receipt completion, and donation/non-donation isolation.
- Consumable first use, replay, concurrent final-unit spend, insufficient balance, cross-item use-ID conflict, and crash between spend and effect.
- Rewarded Ad Aura remains dormant: verify product/Aura IDs stay empty and no ad presentation/access flow is exposed. Do not treat this optional feature as a launch gate.
- Mobile, PC, and gamepad controls; low-end Android frame rate, memory, camera, and UI scale.

## Validation status

Static source review and documentation updates only. Pinned Luau syntax compilation passed on source commit `47edc359b54603b644341b0de9419f1f42561d31` (run #52463742560). No Roblox-aware type analysis, Roblox Studio runtime test, DataStore fault injection, multiplayer test, purchase test, or mobile performance test has been performed. This project must not be marked release-ready until the staging matrix passes.
