# Developer Product Receipt Architecture

Status: router and generic receipt-completion ledger implemented; product-family handlers and Studio validation remain pending.
Branch: `feat/data-recovery-shutdown-hardening` / PR #16.

## Single entry point

`DeveloperProductReceiptRouter.lua` owns the experience's only assignment to
`MarketplaceService.ProcessReceipt`. Product services register exact product IDs
and server-side receipt handlers before the router is initialized in
`Bootstrap.server.lua`.

The router:
- Rejects invalid receipt metadata.
- Dispatches only explicitly registered product IDs.
- Rejects duplicate registrations.
- Converts handler errors or invalid return values to `NotProcessedYet`.
- Returns `PurchaseGranted` only when the registered handler explicitly confirms success.
- Leaves unknown product IDs unresolved instead of acknowledging an unhandled purchase.

Do not add another `ProcessReceipt` assignment in a product service. Do not initialize
the router until every product family has registered its configured IDs.

## Product-family boundaries

| Family | Intended benefit | Durable record |
|---|---|---|
| Donations | Lifetime donor total and donor leaderboard projection | Existing v2 sharded donation receipt ledger |
| Revive / Second Chance | One-time use in the current expedition | Dedicated consumable grant + receipt completion |
| Trail Hint / Explorer assistance | One-time hint or assistance grant | Dedicated consumable grant + receipt completion |
| Rewarded-ad Aura | Permanent ownership of the dedicated cosmetic Aura | Aura ownership + non-donation receipt completion |

Donation totals must include only donation products. Never infer a donation from
price, product name, or client input; route by configured product ID.

## Recoverable receipt completion

`DeveloperProductReceiptLedger.lua` uses the separate
`MythicSummit_DeveloperProductReceipts_v1` DataStore. It is intentionally not part
of the per-player session-fencing set: records are keyed by Roblox PurchaseId and
are globally idempotent, rather than mutable player profile snapshots.

`GetStatus()` returns four explicit states: `Completed`, `Pending`, `Unavailable`, or `Conflict`. A storage read failure is never treated as a fresh receipt; handlers must return `NotProcessedYet` on `Unavailable` or `Conflict`.

The supported two-phase pattern is:

1. Validate the exact product ID and current player session.
2. Check whether the matching PurchaseId is already marked Completed.
3. If not completed, commit the product-family grant durably. The grant operation
   itself must be idempotent (for Aura, ownership is a boolean set to true).
4. Mark the receipt Completed using UpdateAsync, validating PurchaseId, ProductId,
   and PlayerId identity.
5. Return PurchaseGranted only after the completion record is confirmed.

If the grant commits but the completion write fails, return NotProcessedYet.
Roblox may retry; the handler repeats the idempotent grant and then completes the
receipt. A conflicting record or storage uncertainty fails closed. Never mark a
receipt completed before the durable benefit exists.

The ledger accepts PurchaseIds up to 48 characters because its key uses the
`p_` prefix and Roblox DataStore key names have a bounded length. Verify the actual
receipt format in Studio before enabling products.

## Required handler contract

Every product-family handler must:
1. Validate receipt fields and the configured product ID.
2. Require the player's current session to be ready when the grant mutates player data.
3. Use PurchaseId as the idempotency key.
4. Use a durable idempotent grant followed by receipt completion, or another reviewed
   recoverable transaction design.
5. Return PurchaseGranted only after the durable grant and completion are confirmed.
6. Return NotProcessedYet for unavailable player data, session loss, malformed
   records, storage errors, or any uncertain outcome.

Roblox can deliver the same unresolved receipt to two servers concurrently. A handler
must therefore be safe across servers, not merely protected by a local Lua table or
per-server debounce. Session fencing and the product grant's own idempotency remain
mandatory; the global receipt ledger alone does not make a non-idempotent grant safe.

## Configuration and release gate

Product IDs are intentionally not invented. `Config.DonationProducts` remains empty
until the creator configures real IDs. No consumable or rewarded-ad product IDs are
registered yet, so the router safely leaves those purchases unresolved. The rewarded
Aura's identity/design is also not selected; no Aura ID is assigned to the ad reward.

Before enabling a product:
- Create its Developer Product in the correct universe.
- Add its ID to server-only configuration and register its family handler.
- Test first purchase, duplicate receipt, simultaneous cross-server delivery,
  DataStore failure between grant and completion, session loss, and retry after rejoin.
- Verify consumables do not modify donor totals.
- Verify permanent Aura rewards survive rejoin and cannot be granted twice.

## Roblox API compatibility

This implementation retains the established `MarketplaceService.ProcessReceipt`
callback as the single dispatcher. Roblox now also documents
`MarketplaceService:BindReceiptHandler()` as an alternative filtered/catch-all
receipt API. Do not mix both approaches casually; any migration should be a separate
reviewed change with Studio verification.

## Current validation status

Static code review only. No real Developer Product IDs are configured and no Roblox
Studio purchase, rewarded-ad, concurrent receipt, or DataStore retry tests have run.


## Consumable inventory grant ledger

`ConsumableInventoryService.lua` stores each player's `revive` and `trail_hint`
balances in a dedicated `MythicSummit_ConsumableInventory_v1` record keyed by UserId.
The coordinator fences that key during session acquisition, adding one DataStore
UpdateAsync operation to a successful join.

A grant commits the receipt identity (PurchaseId, ProductId, and item ID) and
increments the corresponding balance in the same UpdateAsync transaction. Concurrent
servers processing the same receipt therefore converge on one balance increment.
A retry after the inventory commit but before global receipt completion sees the
same receipt identity and returns success without incrementing again. A conflicting
ProductId or item mapping fails closed.

The inventory service exposes server APIs to grant, read, and atomically consume balances.
Consume requires a unique useId and records it in the same UpdateAsync transaction as the
decrement. It returns `(success, newlyConsumed)`: a first successful consume returns
`(true, true)`, an idempotent replay returns `(true, false)`, and a failure returns
`(false, false)`. A replay never decrements the balance again and must never reapply the
gameplay effect. Reusing the ID for another item fails closed. Callers must retain the
same ID when retrying an uncertain operation. This API only deduplicates the inventory
spend; the gameplay effect still needs its own recoverable/claimable state so a server
restart between spend and effect cannot silently lose the benefit. Never decrement
inventory directly from a client RemoteEvent. The actual revive and hint gameplay
triggers are still pending integration.

Receipt identities are retained with the inventory record to guarantee idempotency.
The record has a 3.5 MB safety cap and fails closed before Roblox's per-key limit.
This is a deliberate bounded first implementation; monitor record size before
launch and design a sharded/compacted transaction history before approaching the cap.
No consumable Product IDs are configured or registered.


## Rewarded Ad Aura permanent entitlement

`RewardedAuraReceiptService.lua` is registered with the unified receipt router.
It is intentionally dormant until both `Config.RewardedAuraProductId` and
`Config.RewardedAuraId` are explicitly configured. No Aura name, identity, or
Developer Product ID has been invented.

When configured, the handler requires an active player session, checks the global
receipt ledger, and calls `AuraService.GrantAura`. That operation persists the
Aura's boolean ownership in the existing session-fenced Aura profile. If the server
stops after the Aura ownership write but before global receipt completion, a retry
sets the same ownership flag again and then completes the receipt without creating
a duplicate entitlement. The Aura remains permanent and cosmetic; no consumable
balance or donor total is changed.
