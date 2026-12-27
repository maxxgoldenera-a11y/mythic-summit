# Donor Hall of Fame Staging Test Plan

Status: planned; not yet executed in Roblox Studio.

## Preconditions
- Publish the experience to a private staging place with Studio API access enabled.
- Configure at least four test Developer Products in `Config.DonationProducts` using the explicit server allowlist.
- Confirm the products are Robux Developer Products and that `ProcessReceipt` is the only receipt-grant path.
- Use test accounts; do not enable real-money purchases in a public production server for these checks.
- Tag exactly one anchored BasePart with `DonorHallOfFame`. Confirm the board has enough space for three avatars and readable nameplates.

## Receipt and ranking integrity
1. Purchase each configured test product once. Verify the receipt is persisted before the purchase is acknowledged and the lifetime total matches the receipt's actual Robux spend.
2. Retry the same receipt through the Roblox test workflow. Verify the PurchaseId is counted once and the OrderedDataStore total remains unchanged.
3. Retry a pending receipt after the test account reconnects and receives a newer profile-session generation. Verify the receipt ledger is fenced to the new generation, the existing PurchaseId is recognized, and the lifetime total is not incremented again.
4. Simulate a ranking projection failure after the ledger write. Verify the receipt remains unacknowledged, retry repairs the ranking projection, and the total is not counted twice.
5. Attempt a receipt for an unconfigured product. Verify it is not granted and no donor total changes.
6. Verify the global Top 100 list is ordered from #1 through #100 and each displayed Robux total matches the authoritative donor ledger.
7. Verify the Top 100 list scrolls on touch devices and the first three rows match the three physical podium avatars.

## Avatar and board behavior
1. With at least 100 donors, verify the scrollable board shows ranks #1–#100 in descending lifetime Robux order. With fewer than 100 donors, verify every eligible donor is shown without empty filler rows.
2. With at least three donors, verify only ranks #1, #2, and #3 have physical avatar podiums; #1 is centered, #2 left, and #3 right. Verify each podium shows the correct account avatar, rank, display name, and lifetime Robux total.
3. Add a fourth donor whose total moves into the Top 3. Verify the displaced avatar is removed and all three ranks update on the next refresh.
4. Increase an existing Top 3 donor's total without changing rank. Verify only the displayed total changes and the avatar remains stable.
5. Change the ordering so an existing donor moves between podiums. Verify the avatar is positioned at the new podium and no duplicate model remains.
6. Test an empty leaderboard and fewer than three donors. Verify unused podiums have no stale avatars.
7. Temporarily make avatar/name resolution unavailable. Verify the board remains stable, logs the failure, and retries on a later refresh.
8. Remove and re-add the `DonorHallOfFame` tag quickly. Verify only one refresh loop remains and only one set of display models exists.
9. Test two separately tagged boards. Verify each board has its own display folder and refresh lifecycle.

## Performance and visual checks
- Observe server memory and instance count over several refresh cycles; confirm old avatars, nameplates, and folders are cleaned up.
- Verify idle animations load for both R6 and R15 test avatars. If an animation is unavailable or unauthorized, confirm the board still displays static avatars without errors that stop refreshes.
- Test readability and distance behavior on low-end Android, PC, and console.
- Confirm avatar parts do not collide with or obstruct players and podiums remain anchored.

## Exit criteria
Do not mark this system production-ready until receipt idempotency, ranking recovery, avatar replacement, rapid tag removal/re-add, multi-board behavior, and mobile performance all pass in a published staging experience.
