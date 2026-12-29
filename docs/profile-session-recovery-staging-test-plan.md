# Profile Session and Recovery Staging Test Plan

Status: planned; not executed.
Applies to: `feat/data-recovery-shutdown-hardening` / PR #16 and its session coordinator dependency.

## Safety boundary

- Run only in a separate staging experience/universe with isolated DataStores.
- Do not test destructive reset, lease takeover, or forced DataStore failures against production player records.
- Keep at least two test servers available for cross-server ownership tests.
- Preserve a copy of staging records before fault-injection tests.

## Preconditions

- The complete server module set is installed in ServerScriptService.
- `Bootstrap.server.lua` initializes the session coordinator before player data services.
- DataStore API access is enabled only for the staging universe.
- Test account starts with known profile, checkpoint, aura, memory-fragment, region, consumable-inventory, and donation-ledger records. With donation products disabled, a clean join performs six player-store UpdateAsync fences plus lease acquisition. When any donation product is enabled, it performs 23 store fences plus lease acquisition (six core stores and 17 donation receipt shard/index keys).
- The v2 donation ledger uses 16 receipt shard keys plus one aggregate-index key per player; when donation products are enabled, all 17 keys must be fenced before the session becomes ready.
- Server logs capture UserId, JobId, lease generation, and each store-fencing result.

## Test matrix

| Case | Action | Expected result |
|---|---|---|
| Fresh join | Join with no existing profile records | Lease acquired; all player-scoped stores are fenced to the same generation, including all 16 donation shards and the aggregate index; services become ready only afterward |
| Existing profile | Join with populated legacy/current records | Existing data is preserved while generation is advanced |
| New region preference | Join with no previously saved region preference | Fenced empty region record defaults to Global; region data is available and the player may later choose a region |
| Legacy checkpoint | Join with numeric checkpoint record | Checkpoint value is migrated and preserved in the fenced record |
| Concurrent join | Join the same account on a second server while first lease is active | Second server fails closed; no profile services load there |
| Expired lease takeover | In isolated staging, stop first server renewal and wait for expiry | Second server acquires a higher generation and fences all player-scoped stores |
| Stale write | After takeover, allow a delayed old-generation mutation to resume against profile, checkpoint, and donation receipt shard/index keys | Old-generation mutation is rejected; new-generation data remains intact |
| Lease loss during load | Expire or replace the lease while profile/checkpoint/Aura/Memory Fragment GetAsync is yielding | Load completion rechecks the active generation and does not publish stale loaded state |
| Checkpoint migration lease loss | Allow the checkpoint ExpeditionId migration UpdateAsync to commit, then lose the lease before the load task resumes | The old server does not publish migrated checkpoint state; the player is marked unavailable and must rejoin |
| Checkpoint generation unavailable at load start | Expire the lease between WaitForReady and GetGeneration | Checkpoint loading fails closed and the respawn waiter exits instead of waiting indefinitely |
| Checkpoint save lease loss after commit | Allow checkpoint UpdateAsync to return, then lose/replace the lease before local state is applied | The old server does not publish the saved checkpoint into its local player state |
| Renewal transient failure | Inject transient staging-only renewal errors below the retry limit | Lease remains active if a later retry succeeds |
| Renewal ownership mismatch | Replace/expire the lease in a controlled staging test | Old session becomes unavailable and stops accepting profile mutations |
| Delayed lease acquisition callback | Hold an acquisition UpdateAsync until the original pre-request timestamp would be stale, then let the callback execute | Expiry is evaluated inside the atomic callback; an actually expired lease can be acquired and a still-active lease cannot be stolen |
| Memory Fragment lease loss after commit | Allow a fragment UpdateAsync to commit, then expire/replace the lease before the caller resumes | Old server does not publish fragment attributes or continue reward flow; next valid session loads the committed fragment |
| Aura lease loss after commit | Allow an Aura save to commit, then lose the lease before save returns | Save reports unavailable to stale caller; stale server does not apply/publish Aura state; next valid session restores durable ownership/equip state |
| Abandon during in-flight renewal | Hold a renewal UpdateAsync in a controlled staging test, abandon the session due to a failed flush, then allow the callback to resume | The renewal callback rechecks local session identity/activity and does not extend the abandoned durable lease |
| Checkpoint persistence | Advance through checkpoints, leave, and rejoin | Highest durable checkpoint and expedition ID are restored |
| Summit completion | Complete a summit and rejoin | Summit award is not duplicated for the same expedition; checkpoint reset is durable |
| Summit lease loss after durable reset | Allow the summit receipt and checkpoint reset to commit, then lose the lease before post-award effects | Stale server does not publish stale checkpoint state or start the story; next valid session loads the committed new expedition without a duplicate summit |
| Aura persistence | Unlock/equip an earned aura, leave, and rejoin | Owned and equipped state is restored |
| Memory Fragment persistence | Collect fragments and complete epilogue, then rejoin | Fragment state and story reward recover without duplicate grants |
| Region preference | Set a region, leave, and rejoin | Voluntary region preference is restored and cooldown remains enforced |
| Global leaderboard recovery | Complete a summit while the leaderboard write is unavailable, then rejoin after service recovery | Global ranking is reconciled from the durable profile total |
| Stale global leaderboard callback | Queue a higher summit total, then issue a delayed lower total before the first write flushes | The queued value never regresses; the OrderedDataStore projection remains monotonic |
| Zero-summit profile | Join with a new profile whose durable Summit total is zero | No global OrderedDataStore row is created for the player |
| Legacy zero-score row | Seed a zero-valued global or regional OrderedDataStore row | GetTop filters the row and does not display a player with no earned Summits |
| Regional leaderboard recovery | Complete a summit before region data finishes loading, then allow region load to finish | Current region ranking is reconciled from the durable summit total |
| Region transition | Change from one region to another | The authoritative Regions record switches immediately; old-region OrderedDataStore rows may remain but are excluded from results; new region receives the current total; transition marker clears only after projection succeeds |
| Stale regional projection | Pause an old server's regional OrderedDataStore write, change region in a newer session, then resume the old write | Old write may remain as a derived row but GetTop filters it using the authoritative Regions record; it never appears in the old region |
| Regional membership read failure | Force a Regions GetAsync failure while reading regional leaderboard candidates | GetTop fails closed and does not display unverified entries |
| Regional cache bypass | Prime a server-local cached old RegionId, change the authoritative preference from another server, then query the old regional board | GetTop uses UseCache=false and excludes the player using the current backend value |
| Interrupted region transition | Fail the new-region projection, then rejoin | Transition marker remains durable; next join retries the projection |
| Donation shard fencing | Join after a prior generation has receipt and index data | All 16 shard keys and the index advance to the new generation while preserving receipt IDs and subtotals |
| Donation stale callback | Pause an old-generation receipt callback, complete a newer generation's fencing, then resume the old callback | The old callback cannot mutate either a receipt shard or aggregate index; Roblox can retry it in the current session |
| DataStore outage | Fail a store read/write in staging | Affected data is marked unavailable; no default profile overwrites durable data |
| Flush success | Leave normally | Registered flushers complete before lease release |
| Flush failure | Cause one flusher to fail | Lease is abandoned and expires naturally; it is not released as if data were saved |
| Leave-flush cleanup race | Force PlayerData/Aura persistence to fail while PlayerRemoving handlers execute | Cached profiles remain available until the coordinator finishes or abandons the flush; a missing cache cannot make a failed save look successful |
| Delayed cleanup after rapid rejoin | Delay an old PlayerRemoving cleanup until a newer generation has loaded in the same server | Old Player cleanup cannot clear the new generation's PlayerData, Checkpoint, Aura, or Memory Fragment cache |
| Flush timeout | Hold a staging flusher beyond the deadline | Coordinator stops waiting, abandons lease, and stale writes remain generation-fenced |
| Fast rejoin | Rejoin while previous server is still flushing | New session waits for safe ownership or fails closed; no overlapping writers |
| Shutdown with multiple players | Shut down a staging server with multiple test players | Flushes run concurrently within shutdown deadline; unfinished leases expire for recovery |

## Unified Developer Product receipt router tests

The global receipt dispatcher is implemented in `DeveloperProductReceiptRouter.lua`.
Product-family handlers must be registered before router initialization.

| Case | Action | Expected result |
|---|---|---|
| Single receipt entry point | Inspect the complete server source tree and start the staging server | Only the router assigns `MarketplaceService.ProcessReceipt`; donation service registers a handler and does not assign the callback |
| Unknown product | Deliver a valid receipt whose ProductId has no registered handler | Router returns NotProcessedYet; no family ledger or donor total changes |
| Duplicate registration | Register two handlers for the same ProductId | Second registration is rejected; first handler remains authoritative |
| Handler exception | Force a registered staging handler to raise an error | Router returns NotProcessedYet; receipt remains retryable |
| Invalid handler decision | Make a staging handler return a value other than PurchaseGranted or NotProcessedYet | Router returns NotProcessedYet |
| Donation isolation | Process a configured donation receipt and a configured non-donation consumable receipt | Only donation receipt increases lifetime donor total and DonorTotals ranking |
| Duplicate cross-server receipt | Deliver the same PurchaseId concurrently to two staging servers | Product-family ledger grants the benefit once; both callbacks resolve consistently |
| Receipt retry after storage outage | Fail the family ledger write, then restore storage and redeliver the receipt | First attempt returns NotProcessedYet; retry grants once and then returns PurchaseGranted |
| Session loss during grant | Replace the player's profile generation during a staging grant | Handler does not acknowledge an uncertain or stale-session grant; next valid session safely recovers |
| No configured products | Start with empty product ID configuration | Router initializes, but all product receipts remain unhandled and are never acknowledged |

Consumable and rewarded-ad receipt handlers are implemented but remain unconfigured. Do not mark these cases
passed until staging product IDs, the approved Aura identity, and durable grant semantics are configured and tested.

## Evidence to collect

- Before/after values for each player-scoped DataStore, including all 16 receipt shard keys and the aggregate index.
- Lease token (redacted in shared evidence), JobId, expiry, and generation.
- Logs showing which server was allowed to mutate each profile generation.
- Checkpoint, summit, aura, memory fragment, and region values before and after rejoin.
- Confirmation that no stale server mutation changed records after a higher generation was installed.
- For regional leaderboard tests, capture the OrderedDataStore row and authoritative Regions record separately.

## Exit criteria

- A single account never has two active writers.
- Every player-scoped mutation is rejected after lease loss or generation change.
- A failed/unfinished flush never releases the durable lease early.
- A new server can recover after lease expiry without losing already committed data.
- All player-scoped stores are fenced before any player-facing service reports ready, including all 17 v2 donation ledger keys.
- Regional leaderboards never display a player whose authoritative RegionId differs from the requested board.
- No data is silently replaced with defaults after a load failure.

## Request-budget consideration

Fencing the donation ledger adds 17 standard DataStore UpdateAsync operations per successful player session acquisition. Validate join bursts and DataStore throttling in staging; a partial fencing failure must keep the profile unavailable and must never allow receipt processing.

Regional leaderboard reads now perform one authoritative Regions GetAsync per OrderedDataStore candidate with DataStoreGetOptions.UseCache = false. Roblox normally caches GetAsync values locally for four seconds; bypassing that cache prevents a recently changed region preference from briefly displaying in the old regional board. This costs a backend read for every candidate (up to 50 per call), so monitor read budgets and do not poll this method aggressively. The current implementation scans one bounded candidate page and may return fewer than the requested limit when stale projections occupy that page; correctness and bounded request cost take priority over filling every row. If product requirements later demand full pages, design a separate paginated/batched membership strategy before increasing read volume.

## Static-review caveat

A timeout does not cancel a yielded Roblox task. Safety therefore depends on each durable mutation rechecking the local session state inside its UpdateAsync callback and on the stored SessionGeneration fence. Regional OrderedDataStore rows are derived and are never trusted without checking the authoritative Regions record. This plan must verify those assumptions under real staging races; it is not an executed test report.


### Durable non-donation receipt ledger tests

`DeveloperProductReceiptLedger.lua` writes completion records to the separate
`MythicSummit_DeveloperProductReceipts_v1` DataStore. Product-family handlers are
not yet registered; test this module with staging-only harness calls before enabling
any product.

| Case | Action | Expected result |
|---|---|---|
| First completion | Mark a valid staging receipt completed | One record is stored with matching PurchaseId, ProductId, PlayerId, and Completed status |
| Duplicate completion | Mark the same receipt completed again | Existing matching completion is returned idempotently; no identity fields change |
| Conflicting identity | Reuse a PurchaseId with a different ProductId or PlayerId | UpdateAsync fails closed; existing record is not overwritten |
| Completion storage outage | Inject UpdateAsync failure | MarkCompleted returns false; receipt handler must return NotProcessedYet |
| Lookup storage outage | Inject GetAsync failure | IsCompleted returns false; handler may safely repeat only an idempotent grant before attempting completion |
| Grant succeeds, completion fails | Commit a durable Aura ownership grant, then fail ledger completion | Handler returns NotProcessedYet; retry repeats the idempotent ownership grant and completes the same receipt |
| Completion exists | Deliver a receipt already marked completed | Handler returns PurchaseGranted without granting a second consumable |
| Invalid PurchaseId length | Pass a PurchaseId that would exceed the DataStore key limit with the prefix | Ledger rejects it; no DataStore write occurs |
| Cross-server duplicate | Deliver same PurchaseId concurrently to two servers | Durable grant remains idempotent and the completion record converges to one matching record |

Do not mark these cases passed until executed in a separate staging universe.


| Ledger read failure distinction | Inject GetAsync failure for a receipt lookup | GetStatus returns Unavailable (not Pending); handler does not begin a grant and returns NotProcessedYet |
| Receipt identity conflict | Preload a PurchaseId key with a different ProductId or PlayerId | GetStatus returns Conflict; no grant is attempted and no stored record is overwritten |


### Consumable inventory atomic grant tests

| Case | Action | Expected result |
|---|---|---|
| First revive grant | Grant one valid receipt for `revive` | Balance increases by exactly one and receipt identity is stored |
| Duplicate revive receipt | Grant the same PurchaseId/ProductId/item again | Grant succeeds idempotently; balance does not increase |
| Cross-server duplicate | Process same receipt simultaneously on two servers | UpdateAsync serializes the same key; only one increment occurs |
| Product identity conflict | Reuse PurchaseId with another ProductId or item mapping | Grant fails closed; existing receipt and balance remain unchanged |
| Session lost during grant | Replace/expire the session while UpdateAsync yields | Callback rejects stale generation; no stale Player attribute is published |
| Inventory read outage | Inject GetAsync failure | GetBalance returns nil; do not display a false zero balance |
| Inventory write outage | Inject UpdateAsync failure | Grant returns false; handler returns NotProcessedYet |
| Capacity limit | Simulate serialized inventory beyond 3.5 MB | Grant is rejected before write; no receipt is acknowledged |
| Join fencing | Join a player with existing inventory | Coordinator fences the inventory key to current generation before services publish balance |
| Donation isolation | Complete a consumable receipt | Lifetime donor total and donor ranking remain unchanged |


### Consumable receipt handler integration

| Case | Action | Expected result |
|---|---|---|
| Product map empty | Start server with no configured consumable IDs | Handler registers no IDs; router acknowledges no unknown product |
| First configured purchase | In staging only, map one test product to `revive` | One inventory unit and one completed global receipt |
| Global completion write fails | Allow inventory grant, inject failure in MarkCompleted | Handler returns NotProcessedYet; retry grants no additional unit and completes receipt |
| Global ledger read unavailable | Inject GetAsync failure | Handler returns NotProcessedYet without granting inventory |
| Completed receipt retry | Deliver a matching completed receipt | Handler returns PurchaseGranted without inventory mutation |
| Product mapping conflict | Deliver receipt whose PurchaseId exists with a different ProductId | Inventory grant rejects conflict; no extra unit |






### Summit finish trigger lifecycle tests

| Case | Action | Expected result |
|---|---|---|
| Tag removed | Remove `SummitFinish` from a still-existing BasePart | Its Touched connection is disconnected; it cannot award further summits |
| Tag re-added | Re-add `SummitFinish` to the same valid BasePart | Exactly one active Touched connection is registered |
| Old character touch | Trigger finish touch from a character model that is no longer `player.Character` | No summit award or DataStore write |
| Repeated respawns | Complete multiple character respawns in one server | Awarded-character tracking does not retain old character models |
| Duplicate finish parts | Touch multiple tagged finish parts during the same character life | At most one durable expedition award is committed |

### Region preference RemoteFunction abuse tests

| Case | Action | Expected result |
|---|---|---|
| Rapid region changes | Invoke `SetRegion` repeatedly within two seconds | Remote cooldown rejects repeated requests before additional DataStore writes |
| Concurrent region changes | Start two overlapping `SetRegion` invocations for one Player | Only one update runs; the second receives an in-progress response |
| Invalid region payload | Send non-string, oversized, or unknown region IDs | Request is rejected without DataStore access |
| Player leaves during request | Remove player while region UpdateAsync is yielding | Session-generation checks prevent stale authoritative writes; per-player remote state is cleared |
| Legitimate retry | Retry after cooldown following a transient failure | A new request can proceed; saved transition marker is reconciled safely |

### Client/server RemoteEvent and RemoteFunction abuse tests

| Remote | Test | Expected result |
|---|---|---|
| `AuraRequest` | Send unknown action, non-string action, malformed Aura ID, and unowned Aura ID | Request is rejected; no ownership/equip state changes |
| `AuraRequest` | Spam `GetState` and `Equip` faster than the request cooldown | Server throttles calls; no DataStore write storm |
| `AuraRequest` | Spam `RefreshEntitlements` faster than its dedicated cooldown | MarketplaceService ownership checks remain throttled |
| `AuraRequest` | Try to call server-only Aura grant behavior through the remote | No remote action exists for granting ownership |
| `SummitStoryRemote` | Send unknown/non-string actions and malformed invite target IDs (NaN, infinity, fractional, negative, oversized) | Server ignores invalid input without throwing |
| `SummitStoryRemote` | Spam StartSolo, Invite, and Respond | General remote cooldown and invitation-specific cooldown prevent request flooding |
| `SummitStoryRemote` | Invite a player not at Summit or without a recent server-awarded Summit | No invite is created |
| `SummitStoryRemote` | Accept after invitation expiry, inviter disconnect, or inviter consumes their own story | Duo story does not start |
| All remotes | Change/lose profile session while an action yields | No stale session publishes or mutates authoritative player data |

### Aura entitlement refresh race and abuse tests

| Case | Action | Expected result |
|---|---|---|
| Overlapping entitlement refreshes | Start two MarketplaceService ownership refreshes and let the older one finish last | Only the latest refresh revision publishes cache/attributes |
| Game Pass refresh during leave | Start VIP/Aura pass checks and remove the player before the calls finish | The stale refresh cannot repopulate the cache or set entitlement attributes after cleanup |
| Player leaves during refresh | Trigger PlayerRemoving while ownership checks are yielding | The completed stale refresh does not repopulate the removed player's cache or attributes |
| Client refresh spam | Invoke RefreshEntitlements repeatedly faster than its dedicated cooldown | Marketplace ownership checks are throttled; cached catalog is returned without a new Marketplace call |
| Legitimate purchase completion | Complete a staging Game Pass purchase | Server PromptGamePassPurchaseFinished refreshes entitlements independently of the client throttle |
| Session lost during client refresh | Replace/expire the profile lease while Marketplace checks yield | Remote response reports session unavailable and does not continue a stale profile operation |
| Rapid character respawn | Respawn repeatedly while Aura effects are equipped | Only the current character receives Aura effects; stale character binds do not republish effects |
| Player leaves with Aura equipped | Remove a player while session cleanup is running | Aura effects clear immediately and player/character event connections are disconnected after cleanup |

### Rewarded Ad Aura — dormant, not a current release feature

| Case | Action | Expected result |
|---|---|---|
| Unconfigured product | Start with product ID 0 and empty Aura ID | Handler stays dormant; no product ID is registered |
| First configured receipt | In staging, configure a test product and an existing approved Aura ID | Aura ownership is saved, then receipt is completed |
| Completion write failure | Allow Aura ownership save, fail global MarkCompleted | Handler returns NotProcessedYet; retry does not duplicate ownership and completes receipt |
| Duplicate completed receipt | Deliver the same completed receipt again | PurchaseGranted; ownership remains true |
| Aura profile unavailable | Deliver receipt before Aura profile load or after load failure | NotProcessedYet; no false ownership acknowledgment |
| Session generation changes | Expire/replace session during Aura save | AuraService rejects stale session publication; handler does not complete receipt |
| Wrong product identity | Reuse PurchaseId with another ProductId/PlayerId | Global ledger conflict; handler fails closed |
This feature remains dormant. Keep its Aura ID and product ID empty and do not expose an ad presentation/access flow. No end-to-end rewarded-video tests are part of the current release plan.

### Consumable inventory first-session schema migration

| Case | Action | Expected result |
|---|---|---|
| First join with no inventory record | Coordinator fences a nil inventory key | Fenced record includes SchemaVersion 1, empty Balances and Receipts, and current generation |
| First consumable grant after fresh join | Grant a valid receipt | Initial grant succeeds instead of rejecting the generation-only fence record |
| Existing inventory migration | Fence a pre-existing record with valid inventory fields | Balances and receipt identities are preserved while generation is advanced |


### Consumable inventory atomic use tests

The server-only `ConsumableInventoryService.Consume(player, itemId, useId)` method decrements
one balance through a single session-fenced UpdateAsync. The caller must reuse the same
unique useId when retrying an uncertain request. Gameplay must grant its effect
only when this method returns true; clients must never decrement balances or award effects.

| Case | Action | Expected result |
|---|---|---|
| Consume one available item | Seed one `revive` or `trail_hint` unit and call Consume with a unique useId | Exactly one unit is removed and the server attribute is updated |
| Retry same useId | Simulate a committed decrement with a lost response, then retry the same useId | Returns success without a second decrement |
| Reuse useId for another item | Retry an existing useId with the other item ID | Fails closed; no additional decrement |
| Empty balance | Consume an item with zero balance | Returns false; no effect is granted and balance remains zero |
| Concurrent final-unit use | Issue two server consume calls against a balance of one | Exactly one call succeeds; balance never becomes negative |
| Session loss during consume | Replace the session generation while UpdateAsync yields | Consume returns false; stale server does not publish an attribute or grant gameplay effect |
| DataStore write failure | Inject UpdateAsync failure | Returns false; caller grants no gameplay effect |
| Invalid item ID | Call Consume with an unrecognized item | Returns false and performs no DataStore write |
| Inventory schema mismatch | Seed malformed or wrong-generation data | Returns false; record is not overwritten with defaults |


## Consumable use transaction tests

| Case | Action | Expected result |
|---|---|---|
| First use | Consume one item with a new useId and a positive balance | Returns `(true, true)`; balance decreases exactly once |
| Idempotent replay | Retry the same item with the same useId | Returns `(true, false)`; balance is unchanged and the gameplay effect is not repeated |
| Cross-item ID conflict | Reuse a useId already assigned to Revive for Trail Hint | Returns `(false, false)`; neither balance changes |
| Insufficient balance | Consume an item with zero balance | Returns `(false, false)`; no receipt is written and no effect is granted |
| Concurrent spends | Issue two different useIds concurrently with one item in balance | Exactly one new consume succeeds; balance never becomes negative |
| Ambiguous write retry | Let the first consume commit but simulate a lost response, then retry with the same useId | Retry is recognized as already consumed; caller does not apply the effect twice |
| Session loss | Replace/expire the lease while UpdateAsync is pending | Old-generation use is rejected or reported uncertain; no stale local attribute is published |
| Record size cap | Grow the staging record to the configured safety limit | Consume fails closed; no balance decrement or effect occurs |
| Effect recovery gate | Simulate server shutdown after spend commit but before gameplay effect completion | The feature must not ship until the gameplay action has a durable recoverable state that can resume without a second spend or duplicate effect |

### Durable consumable effect journal tests

`Consume` now atomically records both the inventory decrement and a pending effect intent. A server must apply the pending action idempotently, then call `CompleteEffect`. On player rejoin, `GetPendingEffects` returns unacknowledged intents. This journal does not make arbitrary gameplay effects exactly-once; each effect must be designed as a repeatable state-setting operation.

| Case | Action | Expected result |
|---|---|---|
| First spend creates pending intent | Consume one item with a new useId | Balance decrements once and PendingEffects contains the matching item/useId |
| Crash before effect | Restart server before applying the pending intent | GetPendingEffects returns the same intent; no second spend occurs |
| Crash after effect before acknowledgement | Apply the effect, interrupt before CompleteEffect, then rejoin | The intent is replayed; effect implementation must be idempotent and converge to the same state |
| Complete effect | Apply the effect and call CompleteEffect | Pending intent is removed while UseReceipts remains as the permanent spend dedupe record |
| Duplicate completion | Call CompleteEffect again for the same item/useId | Returns true idempotently; no balance changes |
| Cross-item completion | Complete a useId with a different item ID | Fails closed; pending intent remains |
| Session loss during recovery read | Change generation during GetPendingEffects | Returns nil; no stale intent is published |
| Session loss during completion | Change generation during CompleteEffect | Completion fails closed; next valid session can retry |
| Missing or malformed journal | Seed invalid PendingEffects data | Inventory sanitizer rejects the record; no default overwrite |
| Legacy inventory | Load a schema-v1 record without PendingEffects | It remains readable and is upgraded on its next write |

Revive must converge to the player's server-approved checkpoint state; Trail Hint must converge to a single active hint state for the target obstacle. Neither may apply an additive or unbounded effect during recovery. Do not enable product IDs until both action implementations and their interruption tests are complete.


The `Consume` API only makes the inventory decrement idempotent. It does not by itself provide exactly-once gameplay effects. Revive and Trail Hint must each implement a durable pending/completed effect state or an equivalent idempotent recovery design before their product IDs are enabled.


### Checkpoint trigger lifecycle tests

| Case | Action | Expected result |
|---|---|---|
| Checkpoint tag removed | Remove `Checkpoint` from a still-existing BasePart | Its Touched connection is disconnected and its ID/CFrame registration is cleared |
| Checkpoint tag re-added | Re-add `Checkpoint` to the same valid BasePart | Exactly one Touched connection is registered |
| Reuse removed checkpoint ID | Remove a tagged checkpoint, then tag a replacement BasePart with the same ID | The replacement can register and becomes the only active checkpoint for that ID |
| Old character touches checkpoint | Trigger Touched using a character model that is no longer `player.Character` | No DataStore write or checkpoint advancement occurs |
| Character changes during save | Touch a checkpoint while the current character is valid, then respawn while checkpoint UpdateAsync is yielding | If the durable write commits and the player session generation remains active, the player's checkpoint state/attributes are synchronized despite respawn; no old-character teleport or stale-session mutation occurs |


## Independent Claude audit remediation — 2026-12-28

The following fixes were applied after the independent PR #16 audit. These are implementation notes and staging requirements, not claims that Roblox runtime tests have passed.

| Finding | Change | Required verification |
|---|---|---|
| H1 shutdown misses departed players | BindToClose now waits on the shared in-flight `flushing` registry, including PlayerRemoving flushes for players no longer returned by GetPlayers; still bounded by the shutdown deadline. | Last player leaves while a flush is delayed, then shutdown; verify BindToClose waits until flush completes or deadline. |
| H2 leave during preparation abandons lease | PlayerRemoving now waits for the preparation task to finish. Preparation releases a partial lease itself; if readiness was published, the normal flush barrier runs. | Leave during lease acquisition and during each store fence; immediate same-server and cross-server rejoin. |
| H3 failed lease acquisition leaves player stuck | Acquisition/preparation failures now set unavailable state and kick with a clear rejoin message. The lease-loss watchdog also kicks instead of leaving a non-ready player in the server. | Expired lease, conflicting live lease, transient DataStore failure, and mid-session lease loss. |
| H4 stale ready flag from prior Player instance | WaitForReady now waits on the current Player instance's ProfileSessionReady/ProfileSessionUnavailable attributes, then validates the coordinator lease. | Same-server rapid rejoin while the previous Player instance is still flushing. |
| H5 checkpoint respawn races Workspace/spawn placement | Respawn waits boundedly for HumanoidRootPart and Workspace parenting, yields one Heartbeat for spawn placement, then revalidates the current character/session before PivotTo. | Repeated respawn at saved checkpoint with StreamingEnabled and delayed character parenting. |
| M1 lost reset response blocks recovery | ResetAfterSummit recognizes the already-committed postcondition (same generation, checkpoint zero, non-empty different ExpeditionId) and synchronizes local state idempotently. | Commit reset, simulate lost response, retry without awarding a second Summit. |
| M2 Marketplace errors erase equipped Aura | Entitlement refresh now distinguishes unknown verification from confirmed non-ownership. Unknown fails closed for access but does not overwrite the last cache; AuraService no longer clears the persisted Equipped selection merely because current access is unavailable. | Marketplace API error during load/refresh; selection remains stored, effect stays hidden until ownership is verified. |

### Additional required race tests

| Case | Action | Expected result |
|---|---|---|
| Departed flush + shutdown | Last player leaves while a registered flush callback is delayed; invoke BindToClose | Shutdown waits for the departed player's in-flight flush until completion or the bounded deadline. |
| Leave during preparation | Remove Player during Acquire and during each store fence | Preparation owns cleanup; partial lease is released and is not abandoned for the full lease duration. |
| Preparation exception | Inject an exception before readiness is published | Partial lease is released, player receives a clear rejoin message, no service treats the profile as ready. |
| Live lease conflict | Join while another server owns a valid lease | After bounded acquisition attempts, player is kicked with a safe explanatory message rather than remaining stuck. |
| Same-server rapid rejoin | Rejoin while previous Player's flush is in progress | New Player instance cannot observe stale readiness; waits for cleanup or receives the bounded rejoin message. |
| Mid-session lease loss | Force renewal/ownership failure after readiness | Player is marked unavailable and removed from the unusable session; stale writes remain fenced. |
| Checkpoint character not yet in Workspace | Delay parenting after CharacterAdded and allow spawn placement to run | Respawn waits, then places the current character at the saved checkpoint. |
| Checkpoint reset response lost | Commit reset but return a simulated error to caller; invoke reset again | Existing reset is recognized and local checkpoint/expedition state synchronizes; Summit is not awarded again. |

### Personal-best timing tests

| Fresh Base Camp run | Join with checkpoint 0, remain idle, then move away from spawn | Idle time is excluded; the server starts the timer only after deliberate movement |
| Partial checkpoint rejoin | Leave after checkpoint 1 or later, then rejoin and finish | Summit can still be earned, but no personal-best duration is submitted for the partial run |
| Death during timed run | Start from Base Camp, progress, die, and respawn in the same server | Run timer continues; the checkpoint travel gate restarts for the new character |
| Summit reset and next run | Complete a timed run and reset the expedition | Timer is cleared and does not restart until a fresh character spawns and moves from Base Camp |
| Faster personal best | Complete a valid full run faster than the stored BestTimeMs | The lower duration replaces the stored personal best |
| Slower personal best | Complete a valid full run slower than the stored BestTimeMs | The existing personal best remains unchanged |
| Lost summit response | Commit Summit receipt and BestTimeMs, then simulate a lost response and retry | Summit count and personal best remain idempotent; the retry cannot regress either value |
| Invalid run duration | Attempt to submit a negative, non-finite, too-short, or over-24-hour duration | The run duration is ignored; the Summit award path remains independent |

### First Summit badge tests

| Badge ID disabled | Keep `Config.Badges.FirstSummit = 0` | No BadgeService request is made and Summit gameplay is unaffected |
| Badge enabled | Configure a valid enabled experience badge and complete a first Summit | Badge is awarded server-side after the durable Summit receipt |
| Existing Summit owner | Join with `Summits >= 1` and a valid badge ID | Join-time recovery attempts the badge without requiring another Summit |
| Already owns badge | Join with the badge already owned | No duplicate award attempt is made |
| Badge service failure | Simulate GetBadgeInfoAsync/UserHasBadgeAsync/AwardBadgeAsync failure | Summit, checkpoint reset, and story still complete; a later join or Summit can retry |
| Player leaves during badge request | Remove player while a BadgeService call yields | No stale profile mutation occurs; badge delivery may complete independently for the UserId |
| Badge disabled | Configure a badge that is not enabled | Award is skipped with a warning; no gameplay progression is blocked |



| Marketplace entitlement unknown | Inject UserOwnsGamePassAsync error on Aura load and refresh | Premium access remains denied until verified; equipped Aura selection is not erased from the saved profile. |

Do not mark these tests passed until run in a separate Roblox staging experience. Luau syntax CI and mock simulations are not substitutes for Roblox Studio, DataStore, MarketplaceService, or multiplayer runtime validation.

| Shutdown during preparation | Invoke BindToClose while a player is still in lease acquisition/store fencing and then remove that player | Shutdown observes the departing marker, waits for preparation-owned release/flush until completion or deadline, and does not report immediate completion. |


## Follow-up hardening after static audit

| Finding | Change | Required staging verification |
|---|---|---|
| Independent flush callbacks were skipped after the first failure | All registered flush callbacks now start concurrently under one shared deadline. Every independent callback gets a chance to finish; any failure still abandons the lease safely. | Force PlayerData flush to fail while Aura, Checkpoint, and Memory Fragment flushes succeed; verify all callbacks execute and lease is not released. |
| Duplicate Developer Product IDs could select the first handler | Router now permanently disables a conflicting Product ID for the server lifetime and returns NotProcessedYet for it. | Register the same test ID for two product families; verify neither family receives the receipt. |
| Consumable receipt markers grew with every successful purchase | After the global receipt ledger confirms completion, the per-player inventory marker is removed best-effort. A completed global receipt remains the durable purchase dedupe source. | Inject a crash before/after global completion and before/after marker cleanup; retries must never increment balance twice. |
| Rewarded Aura could accept a non-ad purchase receipt for the same product | Handler now accepts only ProductPurchaseChannel.AdReward. The rewarded-ad feature remains dormant until separately approved and configured. | Deliver same ProductId with Robux and AdReward channels; only AdReward may proceed. |
| Checkpoint touch did not verify plausible traversal time or root proximity | Added a server-timed minimum segment interval derived from checkpoint distance, plus root proximity validation; final summit touch also requires a short interval after checkpoint 18. | Test normal mobile/PC runs, respawn, lag, short segments, and instant teleport attempts. These checks are a deterrent, not a complete anti-cheat system. |
| Aura effects could remain visible after session loss | AuraService clears replicated effects immediately when profile readiness is revoked or session becomes unavailable. | Force lease loss while Aura is equipped; verify effects disappear before PlayerRemoving cleanup. |
| Checkpoint status had no visible client confirmation | Added a small status toast for successful saves and server-side errors. | Test save success, save failure, too-fast checkpoint touch, mobile safe area, and respawn persistence. |

### Consumable ledger retention note

Successful purchase IDs are now compacted from the per-player inventory after the global receipt ledger has durably marked them completed. The global ledger remains the authoritative purchase dedupe record. UseReceipts now carry completion timestamps. Completed spend IDs are retained for 30 days, then pruned during a later spend; pending effects are never pruned. Legacy spend IDs without timestamps remain retained. This gives server-generated use IDs a 30-day idempotency window; do not reuse use IDs, and ensure the server never retries an old use after that window. The existing serialized-size guard remains fail-closed; a future high-volume design should shard the spend journal without weakening atomic decrement semantics.

### Checkpoint integrity limitation

Time-and-distance gates plus root proximity reduce trivial teleport-based progression, but do not prove that every obstacle was completed legitimately. Do not describe this as a complete anti-cheat system. Add server-validated obstacle completion tokens for any checkpoint segment that needs stronger competitive integrity.


### Conditional donation receipt join fencing

| Configuration | Expected join fencing |
|---|---|
| DonationProducts is empty or all values are false | Six core player-store fences plus lease acquisition; no donation receipt writes |
| At least one donation product is enabled | Six core player-store fences plus all 17 donation receipt fences and lease acquisition |
| Product ID is configured but handler registration conflicts | Router disables the ambiguous product; staging must confirm the receipt remains NotProcessedYet |

Verify that adding the first enabled donation product causes all 17 receipt keys to be fenced before ProfileSessionReady becomes true. Verify that removing all enabled donation products skips those 17 writes while every donation receipt is rejected by the allowlist.


### Donation ledger v1 migration gate

The active donation ledger namespace is v2. The current configuration has no enabled donation Developer Product IDs, so there is no expected production v2 receipt history from this branch. Before launch, verify whether any earlier build ever accepted real donations into a v1 ledger. If it did, stop and design a tested migration/reconciliation; do not assume v2 is populated or silently discard v1 lifetime totals. If no production receipts ever existed, document that confirmation and start v2 cleanly.
