# Shared profile session coordination

## Implemented in this branch

The server bootstrap starts `ProfileSessionCoordinator` before any player-scoped service. The coordinator acquires a per-user lease, then fences these six player-scoped stores before marking the player profile ready:

| Store | Record key |
| --- | --- |
| `MythicSummit_PlayerProfiles_v1` | `tostring(UserId)` |
| `MythicSummit_Checkpoints_v1` | `tostring(UserId)` |
| `MythicSummit_AuraProfiles_v1` | `tostring(UserId)` |
| `MythicSummit_MemoryFragments_v1` | `tostring(UserId)` |
| `MythicSummit_Regions_v1` | `tostring(UserId)` |
| `MythicSummit_DonationReceipts_v1` | `"user_" .. tostring(UserId)` |

The coordinator must fence the exact key used by the corresponding service. Donation receipts use the `user_` prefix; fencing only the bare UserId would leave the actual receipt ledger unfenced.

Each record stores `SessionGeneration`. Player-scoped mutations in these services use `UpdateAsync` and reject a record whose generation does not match the active session. The checkpoint service migrates legacy numeric checkpoint values into a versioned record and persists an `ExpeditionId`.

Global, regional, and donor leaderboard indexes are derived data, not authoritative player profiles. Their writes use monotonic maximum updates so a stale server cannot lower a score. The profile session lease itself is stored separately in `MythicSummit_ProfileSessions_v1`; it includes a unique token, JobId, PlaceId, expiry, and monotonically increasing generation. Renewal and release require matching token and generation. Lease renewal failure makes the local session unavailable; services must fail closed.

## Summit award recovery

A completed route has a persisted `ExpeditionId`. The profile stores `LastAwardedExpeditionId`; the summit award is idempotent for that expedition. The award receipt is committed before checkpoint reset. Reset requires the exact expedition ID and checkpoint 18, then rotates the ID.

This recovers the critical interruption window where the award committed but checkpoint reset did not: the same expedition can retry the reset without incrementing Summits again. Post-award side effects run after a successful reset. This is not a distributed transaction across every leaderboard/story side effect; those effects still require Studio/live DataStore validation and future recovery hardening.

## Flush and release

The coordinator registers flush barriers for PlayerProfiles, Checkpoints, AuraProfiles, and MemoryFragments. On leave/shutdown it waits for these services before attempting token-checked lease release. If a flush or release fails, the lease is retained until expiry rather than knowingly releasing ownership while writes may still be active.

Region preferences and donation receipt writes are generation-fenced at mutation time. They are not part of the registered flush list because they are written through direct `UpdateAsync` operations. This still needs concurrency and shutdown testing.

## Known storage risks

- Six per-player fencing writes happen during join. This adds DataStore request-budget and latency pressure and must be load-tested.
- Donation receipt IDs are currently retained in a per-user map. The map can grow over time and must be bounded or compacted before high-volume production use without weakening Roblox receipt idempotency.
- The leaderboard indexes are derived and may temporarily lag authoritative profile state if an index write fails. Recovery/reconciliation must be tested.
- A crash after checkpoint reset but before all leaderboard/story side effects can leave those derived effects incomplete. This is not an atomic multi-store transaction.

## Mandatory rollout and test gates

This is source integration, not a verified production lock. Before enabling it in a published experience:

1. Audit every `DataStoreService:GetDataStore` and `GetOrderedDataStore` call in the full server tree. Classify each store as authoritative player data, lease, or derived index; verify exact key formats and generation fencing.
2. Deploy the coordinated version to every active server; do not allow old server code that ignores `SessionGeneration` to continue writing.
3. Test two-server contention for the same user.
4. Test lease expiry and takeover, renewal outage, stale writer rejection, and stale release.
5. Test leave/rejoin, shutdown flush, DataStore throttling/failure, and partial store-fencing failure.
6. Test legacy checkpoint migration, sequential checkpoint persistence, and summit receipt recovery after forced interruption.
7. Test duplicate donation receipt delivery, ledger size behavior, and leaderboard reconciliation after an index write failure.
8. Test Aura equip, fragment collection, epilogue reward, and all profile writes under a real Roblox DataStore-enabled Studio test.

No Roblox Studio, live DataStore, Luau analyzer, or multi-server test has been run from this development environment. Do not mark this release-ready until those gates pass.
