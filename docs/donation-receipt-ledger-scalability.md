# Donation Receipt Ledger Scalability Decision

Status: implemented in PR #15 as schema v2; Studio validation pending.
Applies to: PR #15 and the donation receipt subsystem.

## Current constraint

The current implementation stores a player's complete PurchaseId set and lifetime total in one standard DataStore key. It fails closed at 3.5 MB, below Roblox's documented 4 MiB per-key data limit. This is safe against silent receipt-history truncation, but it is not a lifetime-scalable design.

Roblox recommends keeping data that must change atomically in the same key, and splitting records into a small number of deterministic keys only when access patterns or per-key limits require it. Updates across multiple keys are not atomic.

## Implemented v2 layout

Use a fixed, versioned set of 16 receipt shards per player plus one small per-player aggregate index:

- Receipt shard key: `user_<PlayerId>_r2_<ShardNumber>`
- Aggregate index key: `user_<PlayerId>_r2_index`
- Shard number: stable hash of the immutable Roblox `PurchaseId`, modulo 16.
- Each shard stores only its own `PurchaseId -> true` membership and its cumulative Robux subtotal.
- The index stores 16 per-shard subtotals, not receipt IDs. Its lifetime total is the sum of those subtotals.

The shard count and hash algorithm are part of the persisted schema. They must never be changed in place. A future layout requires a new schema version and an explicit migration.

## Receipt processing protocol

1. Validate the receipt and active profile-session generation.
2. Select the shard deterministically from PurchaseId.
3. UpdateAsync the shard:
   - If PurchaseId already exists, return the existing shard unchanged.
   - Otherwise add PurchaseId and increase that shard's subtotal by CurrencySpent.
   - Never mutate the callback's old table.
   - Enforce the serialized per-key safety ceiling.
4. UpdateAsync the aggregate index:
   - Set this shard's indexed subtotal to max(existing indexed subtotal, committed shard subtotal).
   - Never add a delta to the index. Max makes retries and concurrent callbacks idempotent.
5. Sum the index subtotals and monotonically project that total into DonorTotals.
6. Return PurchaseGranted only after the index and ranking projection succeed.

## Recovery and concurrency properties

- If the shard commit succeeds but the index write fails, Roblox retries the receipt. The shard sees the existing PurchaseId and returns its committed subtotal; the retry repairs the index without counting the receipt again.
- If two receipts update different shards concurrently, UpdateAsync on the aggregate index merges each shard's maximum subtotal without overwriting the other shard's progress.
- If two deliveries of the same PurchaseId race, both resolve to the same shard; shard UpdateAsync permits only one increment.
- If ranking projection fails, a retry recomputes the total from the index and repairs the monotonic projection.
- Session generation fences the current attempt, not the durable receipt history.

## Important limitations and safeguards

- This is bounded horizontal headroom, not mathematically unlimited storage. Each shard still has a per-key limit; a full shard fails closed.
- Sixteen shards increase the theoretical per-player receipt storage ceiling, but total experience storage and DataStore request budgets still apply.
- Every receipt requires multiple UpdateAsync operations. Monitor standard and ordered DataStore budgets and throttle/retry transient failures with bounded backoff and jitter.
- Never use a time-based partition unless a stable purchase timestamp is part of the authoritative receipt. A retry crossing a time boundary must not map to a different shard.
- Never increase the shard count or alter the hash algorithm without a versioned migration.
- The existing v1 single-key ledger cannot be silently reinterpreted as v2. Because production donation products are still unconfigured, v2 can be introduced before launch; any staging data must be disposable or explicitly migrated.
- Do not enable production donations until the v2 migration, concurrent retry tests, per-shard capacity tests, and multi-server staging tests pass.

## Rollout status

The code now uses the v2 DataStore namespace and deterministic 16-shard layout. The old v1 namespace is not read or migrated. This is intentional because production donation products remain unconfigured and no production receipt ledger should exist. Any existing v1 staging data is isolated and must not be treated as migrated. Keep production donations disabled until the Studio test plan passes. Do not attempt ad-hoc receipt pruning: deleting old PurchaseIds before Roblox has acknowledged a receipt can permit duplicate credit after a crash/retry.
