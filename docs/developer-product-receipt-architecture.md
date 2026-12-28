# Developer Product Receipt Architecture

Status: router implemented; product-family handlers and Studio validation remain pending.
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
| Revive / Second Chance | One-time use in the current expedition | Dedicated consumable receipt/grant ledger |
| Trail Hint / Explorer assistance | One-time hint or assistance grant | Dedicated consumable receipt/grant ledger |
| Rewarded-ad Aura | Permanent ownership of the dedicated cosmetic Aura | Aura ownership + dedicated receipt idempotency record |

Donation totals must include only donation products. Never infer a donation from
price, product name, or client input; route by configured product ID.

## Required handler contract

Every new product-family handler must:
1. Validate the receipt fields and the configured product ID.
2. Require the player's current session to be ready when the grant mutates player data.
3. Use `PurchaseId` as the idempotency key.
4. Atomically persist the grant and receipt completion, or use a recoverable two-phase
   ledger whose retry path can finish a committed-but-incomplete grant.
5. Return `PurchaseGranted` only after the durable grant is confirmed.
6. Return `NotProcessedYet` for unavailable player data, session loss, malformed
   records, storage errors, or any uncertain outcome.

Roblox can deliver the same unresolved receipt to two servers concurrently. A handler
must therefore be safe across servers, not merely protected by a local Lua table or
per-server debounce. A receipt may also remain unresolved after the callback returns,
so retries must be idempotent.

## Configuration and release gate

Product IDs are intentionally not invented. `Config.DonationProducts` remains empty
until the creator configures real IDs. No consumable or rewarded-ad product IDs are
registered yet, so the router safely leaves those purchases unresolved.

Before enabling a product:
- Create its Developer Product in the correct universe.
- Add its ID to the server-only configuration and register its family handler.
- Test first purchase, duplicate receipt, simultaneous cross-server delivery,
  DataStore failure, session loss, and retry after rejoin in a staging universe.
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
