# Pre-Studio Integration Audit: Player Data and Session Ownership

Status: **source review only**. This document records findings from the current `main` branch and the open implementation branches. It is not evidence of Roblox Studio, live DataStore, or multiplayer validation.

## Executive decision

Do not treat the current implementation branches as release-ready and do not merge them as a single batch. The persistent checkpoint branch, Aura stack, Creator foundation, and obstacle/Trail Item design are separate workstreams with different prerequisites.

The highest-priority technical blocker is a **single per-player cross-server session lease** that protects every player-scoped persistent store used by the experience. A lock around only PlayerProfiles would still allow Checkpoint, Aura, or Memory Fragment writes from a second server.

## Branch and integration snapshot

| PR | Scope | Dependency / integration note |
| --- | --- | --- |
| #3 | Persistent sequential checkpoints | Must be reviewed and integrated before claiming checkpoint progress survives rejoin. |
| #4 | Single-owner Creator Control Center foundation | Owner UserId is a zero placeholder; fail-closed behavior is correct until configured. |
| #5 | Hybrid Adaptive Aura system | Base Aura implementation; requires Studio and entitlement validation. |
| #6 | Aura hardening, Mythic visuals, Memory Fragments | Stacked on #5; includes per-server write serialization and retries, not cross-server session ownership. |
| #7 | Surreal fair obstacle and Trail Item design | Design documentation only; no gameplay code is implemented. |

All listed PRs were observed open and unmerged during this audit. Recheck their live status before any integration.

## Persistent data inventory

| Data domain | Store / branch evidence | Current risk |
| --- | --- | --- |
| Player profile | `MythicSummit_PlayerProfiles_v1` | No cross-server lease. |
| Checkpoints | `MythicSummit_Checkpoints_v1` on PR #3 | Persistent writes are sequential, but no shared player session lease. |
| Aura inventory | `MythicSummit_AuraProfiles_v1` on PR #5/#6 | Per-server save serialization does not prevent another server from writing. |
| Memory fragments and epilogue | `MythicSummit_MemoryFragments_v1` on PR #6 | Updates merge collected fragments, but there is no session ownership or durable reward outbox. |
| Creator audit | `MythicSummit_CreatorAudit_v1` on PR #4 | Global bounded audit list; not a player profile, but writes should remain server-authorized and fail closed. |
| Global / regional leaderboards, donations | Separate aggregate stores | These are not ordinary per-player profile snapshots; retain atomic/idempotent update patterns and audit their own concurrency separately. |

## Findings requiring attention

### 1. A shared session lease must be acquired before any player-scoped profile load

The current PlayerDataService on `main` performs GetAsync without a session lease. PR #3's checkpoint service and PR #5/#6 Aura and Memory Fragment services also load independently. A player can therefore be active in two servers, each with a local snapshot.

A safe design should use one lease key per UserId in a dedicated session-lock DataStore. The lease record should include:
- a unique session token generated for this server/player join;
- the owning JobId and PlaceId for diagnostics;
- an expiry timestamp;
- a monotonically increasing fencing generation if the chosen design can guarantee it.

Acquire and renew through UpdateAsync. Never overwrite a still-valid lease owned by another token. A server may take over only after the lease has expired according to the agreed clock/TTL policy. A lease acquisition timeout must fail closed: do not load player-scoped data, award progress, collect story rewards, or accept purchases that mutate profile state.

### 2. A lease needs fencing, not only a heartbeat

A TTL lease by itself is not a complete stale-writer defense. A server can pause, lose its lease, resume later, and still have an already-started DataStore operation attempt to write. Checking the lease immediately before a write narrows the race but does not atomically couple the lease check to writes in other DataStores.

For strict stale-writer protection, issue a monotonically increasing fencing generation on each successful lease acquisition and persist that generation in every player-scoped record. Each store's UpdateAsync callback must reject an incoming write whose generation is older than the generation already stored. The migration must preserve existing records as generation zero and must not discard existing player progress.

This affects the current checkpoint format: PR #3 stores a bare number, so it cannot carry a fencing generation or expedition run ID. Convert it through a backward-compatible reader that accepts both the legacy number and the new versioned table, then writes the new shape only after a successful, validated session acquisition. Aura and Memory Fragment records also need versioned session metadata.

If the implementation cannot enforce fencing consistently across all player-scoped stores, describe it as a best-effort lease and keep it a release blocker rather than claiming strict cross-server protection.

### 3. Lease renewal and loss must be treated as a state transition

Renew well before expiry with jitter. If renewal fails transiently, retry while the current lease remains valid. If ownership is lost, the server must mark the session unavailable, stop accepting profile mutations, and avoid saving stale snapshots. Do not silently continue in a degraded writable state.

### 4. Release must be token-checked and happen after all profile saves

Release with UpdateAsync only when the stored token still matches this session. Never blindly delete a lock key.

PlayerRemoving and BindToClose must:
1. stop new profile mutations;
2. wait for in-flight profile writes;
3. save each loaded player-scoped service;
4. release the lease only after every registered service has completed or reported a terminal failure.

A central coordinator or explicit service registration is preferable to independent service locks. An early release by PlayerDataService while Aura/Checkpoint/Memory Fragment saves are still running would reopen the duplicate-session race.

### 5. Checkpoint persistence requires special handling

PR #3 persists the checkpoint ID and applies it only after a successful DataStore update. Its reset-after-summit operation intentionally writes zero, so the ordinary monotonic `max(current, target)` rule must not be applied to resets. Keep reset and progression as distinct validated operations. Ensure a checkpoint save cannot race a reset, and ensure failed persistence does not advance the player's local checkpoint.

### 5. Summit award and checkpoint reset are a cross-store transaction

PR #3's SummitService resets the persistent checkpoint to zero **before** calling PlayerDataService.AddSummit. This prevents farming by respawning at checkpoint 18, but creates a lost-progress window: if the Player Profile UpdateAsync fails after the checkpoint reset succeeds, the player loses the completed route without receiving a summit.

Simply reversing the two calls is not safe: if the summit write succeeds and checkpoint reset fails, a rejoin or repeated finish touch could award the same completed route again. The two DataStores cannot be made atomic by ordering alone.

Before release, introduce a durable, idempotent route-completion receipt:
- identify each completed expedition with a unique run/attempt ID persisted with checkpoint progression;
- atomically record the summit award against that run ID in the Player Profile store (or a dedicated receipt store with a carefully defined recovery protocol);
- make repeated award attempts for the same run ID return the original result without incrementing again;
- reset the checkpoint only after the award receipt is confirmed;
- recover a confirmed award with a pending checkpoint reset on next join;
- ensure the route attempt ID changes only when a new expedition is legitimately started.

Do not implement a quick call-order swap. This needs an explicit recovery state machine and failure-injection tests.

### 7. Aura and Memory Fragment services need the same session readiness contract

PR #6 serializes Aura saves only within one server. That protects against stale local writes but not two different servers. Memory Fragment updates merge unique IDs, which helps idempotency, but epilogue completion and the Aura reward grant can still be interrupted between stores.

Do not award `Beyond the Summit` until:
- the session lease is valid;
- the six fragments are confirmed in the authoritative persisted profile;
- epilogue completion is persisted;
- the Aura reward grant is confirmed or a durable retry/outbox record is written.

A later-join repair is useful, but it is not equivalent to a durable reward outbox.

## Recommended integration architecture

1. Add a dedicated `ProfileSessionService` with one lease per UserId, unique token, lease expiry, renewal, ownership checks, token-checked release, and explicit unavailable/lost states.
2. Have PlayerDataService own player join admission and acquire the lease before other profile services load.
3. Expose a narrow server-only session API: `WaitForSession(player)`, `IsSessionValid(player)`, `RegisterStore(player, serviceName, saveAndFlushCallback)`, and `ReleaseAfterFlush(player)`. Keep the lease token private to the server module.
4. Register Checkpoint, Aura, and Memory Fragment persistence with the coordinator. Every mutation path must check the session state immediately before starting a write.
5. Make shutdown/removal idempotent. Duplicate cleanup calls must wait for the same flush operation rather than releasing early.
6. Integrate on a branch containing the persistent checkpoint work and the Aura/Memory Fragment stack only after their base PRs are reviewed. Avoid cherry-picking a lock into one branch and forgetting another service.
7. Add a migration note and a private test plan before enabling the lock in a live experience. Never test destructive reset behavior against production player data.

## Required validation matrix

- Same UserId joins two servers while the first lease is valid: second server is denied profile loading and all profile mutations.
- First server leaves cleanly: all registered stores flush, then the matching token releases; second server can join.
- First server crashes: second server remains blocked until lease expiry, then takes over safely.
- Renewal DataStore outage: transient retries occur; once lease validity cannot be guaranteed, writes fail closed.
- Stale server attempts release after a new owner has acquired: token mismatch prevents deletion.
- PlayerRemoving races autosave, checkpoint progression, Aura equip/unequip, fragment collection, and epilogue completion.
- BindToClose with multiple players: each player flushes independently without one slow player blocking all cleanup indefinitely.
- A failed store flush does not cause a false success message or premature lock release.
- Studio two-client test, followed by two separate live test servers using a dedicated test universe/DataStore namespace.
- Rejoin tests confirm profile, checkpoint, Aura inventory/equip, and Memory Fragment state agree.

## Additional source-level issues to audit during implementation

- PlayerDataService's current `saving` flag and PR #6 wait loop need a bounded, observable shutdown policy; never clear a lock while an active write is still running.
- CheckpointService's `saving` flag must serialize checkpoint advancement and summit reset, and cleanup must not erase state while a write is in flight. Summit award and checkpoint reset also need the idempotent run-receipt protocol described above.
- AuraService's per-server save lock must be combined with session ownership, not replaced by it.
- MemoryFragmentService's `busy` flag is local to one server and cannot be treated as a distributed lock.
- Verify service initialization order and PlayerAdded races. The session coordinator must be initialized before profile-owning services connect handlers.
- Ensure a profile-unavailable player cannot reach summit awards, paid entitlement mutations, checkpoint advancement, fragment collection, or Creator-issued profile rewards.

## What is intentionally not implemented in this audit

- No session-lock code has been added yet. Implementing a partial lock in only one service would create false confidence.
- No Speed Coil, Trail Item, obstacle geometry, Game Pass ID, Creator UserId, or map asset has been changed.
- No PR has been merged and no live player data has been touched.

## Exit criteria before calling the profile layer release-ready

- All player-scoped stores use the same lease lifecycle.
- Every mutation checks valid session ownership.
- Shutdown and player-leave flush all stores before token-checked release.
- Failure paths are fail-closed and observable.
- Automated/static Luau checks pass where available.
- Studio and multi-server DataStore tests pass in a private test universe.
