# Shared Profile Session Coordination

## Implemented in source

The server bootstrap starts `ProfileSessionCoordinator` before any player-scoped service. The coordinator acquires a per-user lease, then fences seven single-key player-scoped stores before marking the player profile ready. It adds all 17 v2 donation receipt key fences only when at least one donation product is enabled.

| Store | Record key |
| --- | --- |
| `MythicSummit_PlayerProfiles_v1` | `tostring(UserId)` |
| `MythicSummit_Checkpoints_v1` | `tostring(UserId)` |
| `MythicSummit_AuraProfiles_v1` | `tostring(UserId)` |
| `MythicSummit_MemoryFragments_v1` | `tostring(UserId)` |
| `MythicSummit_Regions_v1` | `tostring(UserId)` |
| `MythicSummit_ConsumableInventory_v1` | `tostring(UserId)` |
| `MythicSummit_DonationReceipts_v2` | `user_<UserId>_r2_s1` through `user_<UserId>_r2_s16`, plus `user_<UserId>_r2_index` |

The coordinator must fence the exact key used by the corresponding service. The donation ledger uses 16 deterministic shards and one fixed aggregate index; fencing only the bare UserId or only one shard would leave part of the receipt ledger unfenced.

Each player-scoped record stores `SessionGeneration`. Player-scoped mutations use `UpdateAsync` and reject records whose generation does not match the active session. The consumable inventory record initializes its schema/balance/receipt maps during fencing so a first-ever grant can be sanitized safely. The checkpoint service migrates legacy numeric checkpoint values into a versioned record and persists an `ExpeditionId`.

Join fencing is conditional. With donation products disabled, a clean join performs seven player-store UpdateAsync fences plus lease acquisition. When any donation product is enabled, 17 donation receipt shard/index keys are added (24 store fences plus lease acquisition). This is an explicit request-budget and join-latency release risk; test both configurations with 1, 5, 10, and 20 concurrent joins in staging.

Global Summit, regional, and donor leaderboard indexes are derived data, not authoritative player profiles. Global Summit and donor totals use monotonic projections. Regional membership is verified against the authoritative Regions store when reading regional rankings. These are derived projections and must be tested for lag, stale rows, and read failures.

The profile session lease itself is stored separately in `MythicSummit_ProfileSessions_v1`; it includes a unique token, JobId, PlaceId, expiry, and monotonically increasing generation. Renewal and release require matching token and generation. Renewal failure makes the local session unavailable; services must fail closed.

## Summit award recovery

A completed route has a persisted `ExpeditionId`. The profile stores `LastAwardedExpeditionId`; the Summit award is idempotent for that expedition. The award receipt is committed before checkpoint reset. Reset requires the exact expedition ID and checkpoint 18, then rotates the ID.

This recovers the interruption window where the award committed but checkpoint reset did not: the same expedition can retry the reset without incrementing Summits again. Post-award side effects run only after the active session/generation is revalidated. This is not a distributed transaction across every leaderboard/story side effect; those effects still require Studio/live DataStore validation and recovery tests.

## Flush and release

The coordinator registers flush barriers for PlayerProfiles, Checkpoints, AuraProfiles, and MemoryFragments. On leave/shutdown it waits for these services before attempting token-checked lease release. If a flush or release fails, the lease is abandoned locally and retained until expiry rather than knowingly releasing ownership while writes may still be active.

Region preferences, donation receipt mutations, and consumable inventory mutations are written through direct UpdateAsync operations and are generation-fenced at mutation time. They are not part of the registered flush list because each mutation is durable at the point of its own UpdateAsync commit.

## Known storage risks

- The seven default store fences (or 24 when donation products are enabled) add DataStore request-budget and latency pressure. Full retry/join-burst behavior has not been tested.
- Donation receipt v2 uses 16 deterministic shards and one fixed-size aggregate index. Each shard has a 3.5 MB safety cap and fails closed rather than dropping old PurchaseIds. The old v1 namespace is intentionally not read or migrated because no production donation products are configured.
- Consumable inventory retains receipt and use IDs for idempotency and fails closed at its configured record-size safety cap. Do not prune IDs without a proven tombstone/retention design.
- The separate Developer Product receipt-completion ledger is keyed by PurchaseId. A receipt is acknowledged only after its product-family durable grant is complete.
- Leaderboard indexes are derived and may temporarily lag authoritative profile/receipt state if a projection write fails. Retry and reconciliation behavior must be tested.
- A crash after checkpoint reset but before all leaderboard/story side effects can leave those derived effects incomplete. This is not an atomic multi-store transaction.
- Consumable spend idempotency does not guarantee gameplay effect delivery. Revive and Trail Hint still require durable pending/completed effect recovery before their products are enabled.

## Mandatory rollout and test gates

This is source integration, not a verified production lock. Before enabling it in a published experience:

1. Audit every `DataStoreService:GetDataStore` and `GetOrderedDataStore` call in the full server tree. Classify each store as authoritative player data, lease, or derived index; verify exact key formats and generation fencing.
2. Deploy the coordinated version to every active server; do not allow old server code that ignores `SessionGeneration` to continue writing.
3. Test two-server contention for the same user.
4. Test lease expiry/takeover, renewal outage, stale writer rejection, in-flight renewal abandonment, and stale release.
5. Test leave/rejoin, shutdown flush, DataStore throttling/failure, and partial store-fencing failure.
6. Test legacy checkpoint migration, sequential checkpoint persistence, and Summit receipt recovery after forced interruption.
7. Test first-ever and duplicate donation receipts, shard/index retry, ranking projection failure, capacity behavior, and generation fencing across all 17 receipt keys.
8. Test consumable first grant, duplicate PurchaseId, first spend, replay, concurrent final-unit spend, record-size cap, and interrupted effect recovery.
9. Test Aura equip, fragment collection, epilogue reward, and all profile writes under a real Roblox DataStore-enabled Studio test.

No Roblox Studio, live DataStore, Luau analyzer, or multi-server test has been run from this development environment. Do not mark this release-ready until those gates pass.
