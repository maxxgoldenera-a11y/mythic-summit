# Shared profile session lease — integration gate

This branch adds the first isolated lease primitive for cross-server ownership.

## Lease record
The `MythicSummit_ProfileSessions_v1` store keeps one record per user with a unique session token, Roblox JobId and PlaceId, expiry timestamp, and monotonically increasing fencing generation.

A server can acquire only an absent or expired valid lease. Renewal and release require an exact token + generation match. An invalid/corrupt lease record fails closed. A server that cannot renew marks its local lease inactive and must stop player-data mutations.

## API
- `Acquire(player)` returns `success, generation`.
- `IsActive(player)` checks the local lease and expiry.
- `GetGeneration(player)` returns the current fencing generation only while active.
- `Release(player)` is intended to run only after every player-scoped service has flushed.

## Critical integration gate — NOT YET PRODUCTION-READY
This module is deliberately not wired into Bootstrap yet. A lease alone is insufficient: every player-scoped store must persist and validate the generation inside its own `UpdateAsync` callback. Otherwise a stale server could still write after its lease expires.

Before activation, integrate and test:
1. PlayerProfiles, Checkpoints, AuraProfiles, and MemoryFragments.
2. Backward-compatible migration of legacy checkpoint numeric values.
3. Centralized player load ordering: acquire lease before any profile load.
4. Centralized shutdown: stop mutations, wait for in-flight writes, flush every service, then token-checked release.
5. Summit expedition receipt/recovery so a completed route cannot be consumed without a durable summit award.
6. Two-server contention, expiry/takeover, renewal outage, stale writer, stale release, and shutdown tests.

Do not enable this module in a published experience until all six gates are complete and Roblox Studio / multi-server tests pass.
