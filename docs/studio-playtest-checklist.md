# MYTHIC SUMMIT — Roblox Studio playtest checklist

Run this only after the server modules and the generated greybox have both been placed in the same Studio experience.

## Before first Play test
- Enable Studio API access only in a separate test experience, not the live production place.
- Confirm the server modules are installed under ServerScriptService and Bootstrap.server.lua is a Script directly inside ServerScriptService.
- Run the Command Bar generator once. Confirm Workspace.MYTHIC_SUMMIT_GENERATED exists.
- Confirm the 18 checkpoint pads have tag Checkpoint and integer CheckpointId attributes 1–18.
- Confirm the finish pad has tag SummitFinish.
- Confirm the generated global summit board has tag TopSummitsBoard and the donor sign has tag DonorHallOfFame.
- Confirm checkpoint-to-zone mapping matches the route definitions: 1–3 Whispering Forest, 4–6 Azure Falls, 7–9 Forgotten Ridge, 10–12 Frozen Reverie, 13–16 Heaven's Edge, and 17–18 Celestial Summit.
- Confirm all six AuraZone volumes have tag AuraZone and valid ZoneName attributes.
- Confirm all six Memory Fragment parts have tag MemoryFragment, a valid FragmentId, and a ProximityPrompt.
- Confirm the Waiting Place epilogue prompt has tag LonelySoulEpilogue.

## Session and DataStore checks
Use a separate test universe/place and test accounts. Never use real player progress as a test fixture.
- First join creates the session lease and fences six core player-store keys. When at least one donation product is enabled, it additionally fences all 17 donation receipt shard/index keys (23 store fences plus lease acquisition).
- Second server cannot acquire the same player's active lease.
- Leaving flushes each service before releasing the lease.
- Rejoining after clean leave acquires a higher generation.
- Delay an old PlayerRemoving cleanup until a newer same-server generation has loaded; old PlayerData/Checkpoint/Aura/Memory Fragment cleanup must not erase the new cache.
- A forced lease-expiry/takeover rejects writes from the older generation.
- DataStore outage during acquire/fencing leaves player data unavailable; no empty profile is saved.
- Legacy numeric checkpoint value migrates to a versioned record without losing the checkpoint number.
- Shutdown waits for profile/checkpoint/Aura/story writes before release.

## Checkpoint and summit checks
- Checkpoints accept only the next sequential ID.
- A checkpoint is applied only after UpdateAsync confirms the saved value.
- Death/respawn returns the player to the saved checkpoint.
- Rejoining preserves checkpoint and ExpeditionId.
- Reaching checkpoint 18 and finishing awards one Summit.
- Verify checkpoint 16 is still in Heaven's Edge and checkpoints 17–18 are in Celestial Summit, including their zone visuals and AuraZone volumes.
- Force an interruption after the Summit receipt but before checkpoint reset; rejoin and retry. The same ExpeditionId must not award a second Summit, and reset must complete.
- After successful reset, checkpoint is zero and a new ExpeditionId is stored.
- A fresh Base Camp run starts timing only after deliberate movement; idle time is excluded.
- Dying during the same run preserves elapsed run time, while the checkpoint travel gate resets after respawn.
- Rejoining at checkpoint 1–18 can finish the climb but must not submit a personal-best time.
- A faster full run replaces BestTimeMs; a slower run and a retry after a lost Summit response cannot regress it.
- A new personal best displays the server-confirmed result toast.
- A stale or mismatched generation cannot advance or reset a checkpoint.

## Aura and story checks
- Aura inventory loads only after session readiness.
- Equip, unequip, free unlock, and story reward writes preserve SessionGeneration.
- With `Config.Badges.FirstSummit = 0`, no badge request is made. With a valid enabled badge ID in staging, the first durable Summit awards it once; badge API failures never block the Summit or story.
- Aura visibility is replicated and local quality settings do not alter ownership.
- Each zone updates CurrentMountainZone once the player enters its volume.
- Each Memory Fragment can be collected once and persists across rejoin.
- Six fragments unlock the epilogue; Beyond the Summit reward persists and repairs if the Aura write was interrupted.

## Leaderboard checks
- Confirm the TopSummitsBoard displays the global top ten summit totals and refreshes without duplicate rows.
- Confirm the DonorHallOfFame board displays the global top three donor avatars, names, ranks, and Robux totals.
- Verify both boards remain stable when their DataStore is empty or temporarily unavailable.

## Interactive obstacle checks
- Confirm the Whispering Root rotates without blocking the only safe route.
- Confirm Azure Falls and Heaven's Edge moving platforms travel smoothly and remain reachable on touch controls.
- Confirm Forgotten Ridge collapsing platforms warn before collision is disabled and restore reliably.
- Confirm Frozen Reverie pendulums and Celestial Summit rotating bridges have readable timing and safe landing zones.
- Test repeated touches, player death during an obstacle cycle, and multiple players using the same obstacle.
- Verify every dynamic obstacle can be passed without paid items or frame-perfect timing.

## World and device checks
- Complete the full route on keyboard, touch, and gamepad.
- Check every landing from the previous platform; no invisible walls or unfair collision.
- Verify the route is completable without gamepasses or Trail Items.
- If Windrunner Boots are implemented, verify no shoe mesh is attached to the avatar; only restrained wind VFX appears around the feet, and movement remains fair on touch/controller.
- Confirm Rewarded Ad Aura remains dormant: IDs empty and no ad presentation/access flow exposed.
- Verify all prompts can be reached and activated with mobile controls.
- Test a low-end Android device for frame rate, memory, touch accuracy, and effect density.
- Test a server with several players for touch-trigger spam, DataStore budgets, and visual replication.
- Verify the route takes the intended first-clear time only after actual playtests; the 45–60 minute target is not yet validated.

## Release gate
Do not publish until every critical item above passes, the remaining story/leaderboard recovery window is addressed, and the Creator IDs / Game Pass IDs / asset permissions are configured. Keep a rollback copy of the place before each major Studio import.
