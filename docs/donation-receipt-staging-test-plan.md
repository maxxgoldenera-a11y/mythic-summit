# Donation Receipt Staging Test Plan

Status: planned; not executed.
Applies to: `feat/donation-receipt-hardening` / PR #15.

## Safety boundary

- Use a separate, published staging experience/universe and staging-only Developer Product IDs.
- Never configure production product IDs or test purchases in the live experience while validating this plan.
- Enable Studio access to API services only for the staging universe and use its own DataStore namespace.
- Do not fabricate receipts from a client, RemoteEvent, or arbitrary server command. Only Roblox MarketplaceService receipt delivery is authoritative.
- Keep donations disabled until every required test passes and the product IDs are explicitly configured.

## Preconditions

- Each staging Developer Product ID maps to exactly `true` in `Config.DonationProducts`.
- `ProcessReceipt` is assigned exactly once by `DeveloperProductReceiptRouter.Init()` after all configured product-family handlers register.
- DataStore access is enabled only in the staging universe.
- A clean test donor account has no prior staging receipt ledger or donor ranking entry.
- Record the initial `LifetimeDonatedRobux`, the selected receipt shard `Total` and the aggregate index's summed subtotals, and OrderedDataStore donor total.

## Sharded-ledger v2 validation

The deterministic 16-shard v2 design is implemented in `DonationReceiptService.lua` and documented in `docs/donation-receipt-ledger-scalability.md`. These tests are mandatory before enabling production donations:

- Verify the same PurchaseId always maps to the same shard across separate servers and server restarts.
- Deliver the same PurchaseId concurrently to multiple servers; exactly one shard increment must occur.
- Force shard commit success followed by aggregate-index failure; retry must repair the index without a second increment.
- Update different shards concurrently; the aggregate index must retain both shard subtotals.
- Force OrderedDataStore projection failure; retry must rebuild the projection from the aggregate index.
- Fill one disposable shard to its safety ceiling; that receipt must fail closed without affecting other shards.
- Verify the aggregate index contains only fixed shard subtotals and remains well below the per-key ceiling.
- Verify the schema version and hash/shard count are stable and cannot silently change.
- Verify PR #16 ProfileSessionCoordinator fences all 16 shard keys and the aggregate-index key to the active generation before ProcessReceipt can run. PR #15 must not be treated as launch-ready without this dependency.
- Simulate a stale old-generation callback after a new server advances the shard/index fences; the old callback must be rejected.

## Test matrix

| Case | Action | Expected result |
|---|---|---|
| First-ever donation | Purchase an allowlisted staging product with generation-only fenced shard/index records and no prior receipt data | Generation-only shard and aggregate-index records are initialized with v2 schema; receipt is recorded once; summed total increases by actual `CurrencySpent`; donor ranking catches up |
| Returning donor | Rejoin with a new profile session generation, then purchase another allowlisted product | Existing durable receipt ledger is accepted across sessions; lifetime total increases exactly once |
| Unconfigured product | Deliver a receipt for a product ID absent from the allowlist through Roblox's supported staging setup | `NotProcessedYet`; no total or ranking increase |
| Invalid allowlist value | Configure a staging product value other than boolean `true` | Product is rejected |
| Duplicate delivery | Allow Roblox to redeliver an unresolved staging receipt, including after the player rejoins with a new session generation | Same `PurchaseId` is not added twice; callback can complete after ranking projection succeeds |
| Session changes after shard and aggregate-index commit | Cause the player session to end after the receipt shard commits but before aggregate-index or ranking projection | Callback returns `NotProcessedYet`; a later retry recognizes the durable receipt and repairs the aggregate index and ranking projection without another increment |
| Ranking write interruption | Cause a controlled staging-only ranking write failure after ledger commit | Callback returns `NotProcessedYet`; retry updates ranking from durable aggregate-index total without adding the receipt again |
| Player not ready | Deliver while profile session is unavailable | `NotProcessedYet`; no receipt is granted |
| Lease lost during ledger mutation | Force a controlled session-loss race in staging | Old generation cannot mutate a newer ledger generation |
| Receipt shard near size ceiling | Exercise a disposable staging receipt shard near the configured cap | New receipt fails closed; no receipt is silently discarded and no duplicate grant occurs |
| Concurrent duplicate processing | Exercise Roblox receipt redelivery across two staging servers | Exactly one ledger increment for a given `PurchaseId`; both callbacks converge to the durable result |
| Rejoin recovery | Leave with an unresolved receipt and rejoin | Roblox redelivery is handled idempotently; no duplicate lifetime total |

## Evidence to collect

- Server output around each receipt attempt, including the receipt ID in staging-only diagnostics if added.
- Before/after durable ledger total and receipt membership.
- Before/after OrderedDataStore donor total.
- Server JobIds and profile session generations for cross-server cases.
- Confirmation that the donor board reflects the persisted top three after its refresh interval.

## Exit criteria

- Every test above passes in staging.
- No client-controlled path can grant donation credit.
- A first-ever donation succeeds with a missing ledger key.
- Receipt history remains valid across profile session generations.
- A duplicate receipt never increases the ledger total twice.
- A ranking projection failure never causes a second ledger increment.
- Product IDs remain unset in production configuration until the owner intentionally configures them.
- Review the receipt ledger capacity strategy before launch: each receipt shard deliberately fails closed at its safety ceiling; the 16-shard layout is bounded headroom, not unlimited storage.

## Important limitation

This plan is not proof of correctness until it is executed in the staging experience. Do not mark PR #15 production-ready based on static review alone.
