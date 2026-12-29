# Social, Monetization & Regional Systems

## Game Passes
- **VIP:** planned cosmetic title/tag and Base Camp lounge; no movement or progression advantage.
- **Aura Premium bundle:** unlocks all eight Premium Auras.
- **Mythic Auras:** Eternal Cosmos, Seraphim Requiem, and Genesis Overlord each use a separate permanent Game Pass. Beyond the Summit is a story reward, not a purchase.
- Radio monetization was intentionally removed; do not reintroduce a paid Radio pass.

Aura ownership is verified server-side by `AuraPurchaseService.lua`. Catalog and equip requests are server-authoritative. The server creates replicated effects for Full Visibility; each client can locally reduce particle/light quality without changing Aura identity. See `docs/aura-system.md`.

## Donations
Use repeatable Developer Products, not Game Passes. Donation products register through the centralized `DeveloperProductReceiptRouter` and use the isolated v2 sharded receipt ledger. The ledger records PurchaseId before the donor ranking projection; the amount comes from the authoritative receipt's actual Robux spend. Never accept a client-supplied amount.

The global Top 100 donor board and Top 3 avatar podiums are implemented in source. Weekly totals, anonymous display preference, and donation kiosks remain to be designed/implemented. Product IDs remain empty until private staging tests pass.

## Consumables and Rewarded Video
- Revive and Trail Hint have separate inventory grant and atomic spend records; gameplay triggers and durable effect recovery are still pending.
- The Rewarded Ad Aura receipt handler grants permanent ownership when configured. Its Aura identity and Developer Product ID are not selected/configured.
- Keep all product IDs empty until complete receipt retry, session-loss, and effect-recovery tests pass.
- Do not let paid consumables bypass checkpoints or make the mountain impossible to complete without payment.

## Player rankings
Top Summits global board and regional summit index services are implemented in source. Top Speedrun is deferred until route progression and server-side timing validation are stable. Avoid rewarding AFK playtime.

## Regional rankings and privacy
Hierarchy: Country → Province/State → City/Region. The allowlist currently includes Indonesia, Jawa Barat, Bandung, DKI Jakarta, Jawa Timur, Surabaya, and Global only.

- Players voluntarily choose a broad public region.
- Explain that the selected region is displayed publicly.
- Do not request GPS, exact coordinates, or street address.
- Store normalized region IDs only.
- Server validates IDs against the curated allowlist.
- Region changes have a 30-day cooldown.
- Region preference persistence and authoritative membership filtering are implemented in source.
- Region selection UI, privacy disclosure/hide-region option, and physical regional boards remain pending.

## Storage and trust boundaries
Use DataStoreService for profiles/receipt ledgers and OrderedDataStore for ranking projections. The server validates Summit awards, pass ownership, receipts, inventory spends, and region IDs. Never trust client arguments for currency, ownership, rank scores, item balances, or location.
