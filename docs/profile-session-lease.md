# Shared profile session coordination

## Implemented in this branch

The server bootstrap now starts `ProfileSessionCoordinator` before any player-scoped service. The coordinator acquires a per-user lease, then fences these stores before marking the player profile ready:

- `MythicSummit_PlayerProfiles_v1`
- `MythicSummit_Checkpoints_v1`
- `MythicSummit_AuraProfiles_v1`
- `MythicSummit_MemoryFragments_v1`
- `MythicSummit_Regions_v1`
- `MythicSummit_DonationReceipts_v1`

Each record stores `SessionGeneration`. Player-scoped mutations in these services use `UpdateAsync` and reject a record whose generation does not match the active session. The checkpoint service migrates legacy numeric checkpoint values into a versioned record and persists an `ExpeditionId`.

Region preferences and donation receipt ledgers are also fenced. Global, regional, and donor leaderboard indexes are derived data and now use monotonic maximum updates so a stale server cannot lower a score.\n\nThe lease record in `MythicSummit_ProfileSessions_v1` includes a unique token, JobId, PlaceId, expiry, and monotonically increasing generation. Renewal and release require matching token + generation. Lease renewal failure makes the local session unavailable; services fail closed.

## Summit award recovery

A completed route has a persisted `ExpeditionId`. The profile stores `LastAwardedExpeditionId`; the summit award is idempotent for that expedition. The award receipt is committed before checkpoint reset. Reset requires the exact expedition ID and checkpoint 18, then rotates the ID.

This recovers the critical interruption window where the award committed but checkpoint reset did not: the same expedition can retry the reset without incrementing Summits again. Post-award side effects run after a successful reset. This is not a distributed transaction across every leaderboard/story side effect; those effects still require Studio/live DataStore validation and future recovery hardening.

## Flush and release

The coordinator registers flush barriers for PlayerProfiles, Checkpoints, AuraProfiles, and MemoryFragments. On leave/shutdown it waits for these services before attempting token-checked lease release. If a flush or release fails, the lease is retained until expiry rather than knowingly releasing ownership while writes may still be active.

## Mandatory rollout and test gates

This is source integration, not a verified production lock. Before enabling it in a published experience:

1. Deploy the coordinated version to every active server; do not allow old server code that ignores `SessionGeneration` to continue writing.
2. Test two-server contention for the same user.
3. Test lease expiry and takeover, renewal outage, stale writer rejection, and stale release.
4. Test leave/rejoin, shutdown flush, DataStore throttling/failure, and partial store-fencing failure.
5. Test legacy checkpoint migration, sequential checkpoint persistence, and summit receipt recovery after forced interruption.
6. Test Aura equip, fragment collection, epilogue reward, and all profile writes under a real Roblox DataStore-enabled Studio test.

No Roblox Studio, live DataStore, Luau analyzer, or multi-server test has been run from this development environment. Do not mark this release-ready until those gates pass.
