# Social, Monetization & Regional Systems

## Game Passes
- **VIP:** cosmetic title/tag, small Base Camp lounge, badge. No movement or progression advantage.
- **Radio:** portable player with curated audio assets permitted for the experience; volume and mute controls. Never accept arbitrary user-supplied asset IDs.
- **Aura:** selectable cosmetic effects with mobile-friendly particle budgets.

Verify ownership on the server with MarketplaceService and cache results per session with safe retry behavior. Store pass IDs in server-only configuration.

## Donations
Use repeatable Developer Products, not Game Passes. Process purchases in MarketplaceService.ProcessReceipt. Grant credit only after confirmed receipt; make processing idempotent using PurchaseId. Never accept a client-supplied Robux amount. Provide anonymous display option and weekly/all-time donor boards.

## Player rankings
Recommended initial categories: Top Summits and Top Speedrun (only when route and timing rules are consistent). Avoid rewarding AFK playtime.

## Regional rankings and privacy
Hierarchy: Country → Province/State → City/Region. Example: Indonesia → Jawa Barat → Bandung.

- Players voluntarily select a broad public region from a curated list.
- Explain that the chosen region is displayed publicly.
- Offer hidden-region/global-only mode.
- Do not request GPS, exact coordinates, or street address.
- Store normalized region IDs, never free-form addresses.
- Validate region IDs on the server.
- Apply a region-change cooldown (e.g. 30 days) and allow policy review.

## Storage and trust boundaries
Use DataStoreService for profiles and OrderedDataStore for ranking indexes. Throttle writes and cache reads. Server validates summit awards, speedrun submissions, pass ownership, receipt grants, and region IDs. Never trust client RemoteEvent arguments for currency, ownership, rank scores, or location.
