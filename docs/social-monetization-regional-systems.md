# Social, Monetization & Regional Systems

## Game Passes
- **VIP:** cosmetic title/tag and Base Camp lounge; no movement or progression advantage.
- **Radio:** portable player with curated audio assets permitted for the experience; volume and mute controls.
- **Aura Premium bundle:** unlocks all eight Premium Auras.
- **Mythic Auras:** Eternal Cosmos, Seraphim Requiem, and Genesis Overlord each use a separate permanent Game Pass. Beyond the Summit is a story reward, not a purchase.

Aura ownership is verified server-side by `AuraPurchaseService.lua`. The catalog and equip requests are server-authoritative. The server creates replicated effects for Full Visibility; the client can locally reduce particle/light quality without hiding the Aura's identity. See `docs/aura-system.md` for setup and remaining Studio tasks.

## Donations
Use repeatable Developer Products, not Game Passes. `DonationReceiptService.lua` processes receipts on the server, maps ProductId to a configured Robux amount, and records PurchaseId in a per-user UpdateAsync ledger before updating the donor OrderedDataStore. Retry behavior must be verified in a private test place. Never accept a client-supplied amount. Donor board, weekly totals, and anonymous display preference remain to be implemented.

## Player rankings
Top Summits global board and regional summit index scaffolds are implemented. Top Speedrun is deferred until route progression and server-side timing validation are stable. Avoid rewarding AFK playtime.

## Regional rankings and privacy
Hierarchy: Country → Province/State → City/Region. The allowlist currently includes Indonesia, Jawa Barat, Bandung, DKI Jakarta, Jawa Timur, Surabaya, and Global only.

- Players voluntarily choose a broad public region.
- Explain that the selected region is displayed publicly.
- Do not request GPS, exact coordinates, or street address.
- Store normalized region IDs only.
- Server validates IDs against the curated allowlist.
- Region changes have a 30-day cooldown.
- Region selection UI and regional physical boards are still needed.

## Storage and trust boundaries
Use DataStoreService for profiles/receipt ledgers and OrderedDataStore for ranking indexes. Server validates summit awards, pass ownership, receipts, and region IDs. Never trust client arguments for currency, ownership, rank scores, or location.
