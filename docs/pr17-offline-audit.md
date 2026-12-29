# PR #17 — Offline Code Audit

Audit scope: social interaction, Base Camp Social Hub, ambient wildlife, world atmosphere/audio, audio preference persistence, Windrunner Boots, global announcements/live events, and public server discovery.

Status: source syntax passes the pinned Luau compiler. No Roblox Studio runtime test has been performed.

## Source-level checks completed

- Server validates social action names, player identity, proximity, consent, cooldown, Group Emote membership, and the six-player cap.
- Custom emote and paired interaction animation IDs remain zero placeholders. UI exposes their catalog entries but reports setup pending until real assets are configured.
- Group Emote membership and pending requests are cleared when players leave. Direct interactions require explicit accept/decline.
- NPC dialogue is server-selected from a fixed informational catalog. No user-generated NPC text, questline, or schedule is present.
- Wildlife behavior is server-side, pathfinding failures are protected, movement attributes are bounded, and no animal interaction/reward remote exists.
- Day/night and weather phase use server time so public servers share the same cycle. Zone-specific weather is replicated through Workspace attributes.
- Weather presentation uses local Atmosphere/Clouds/color/particle transitions. Wind affects only tagged non-collidable foliage and weather particle acceleration; obstacle collision and movement are not modified.
- Audio assets are selected by zone, weather, time-of-day, and cue. Background music/ambience loop; one-shot voice/effect cues do not replay every update.
- Audio preferences are validated server-side and saved through PlayerDataService in the existing session-fenced profile. No new player DataStore or join fence was added.
- Windrunner Boots are free and created in Backpack/StarterGear, have no Handle or avatar shoe mesh, and apply +10% WalkSpeed only while enabled. Foot trails are visual-only.
- Personal-best submission requires the Windrunner Boots baseline. Turning boots off after the run timer starts permanently invalidates that run for PB submission, even if re-equipped.
- Global announcement actions require the experience creator or explicit Config.AdminUserIds. TextService filtering is applied before broadcast/scheduling.
- Scheduled announcements use durable DataStore records and expiring claims. Delivery is at-least-once across failure boundaries; message IDs are deduplicated per server session.
- Live Event state is durable and reconciled from DataStore so servers can recover if MessagingService delivery fails. Milestones: Starting Soon, Started, Ending Soon, Ended.
- Public Server Browser uses MemoryStore presence with TTL, excludes private/reserved servers, revalidates selected public JobIds, rate-limits requests, and uses TeleportService. MemoryStore failure degrades the browser rather than preventing game startup.
- No new BindToClose handler was added; ProfileSessionCoordinator remains the shutdown owner.

## Important limitations / Studio gates

- Original custom emote and paired-interaction animations must be uploaded and their IDs configured.
- Base Camp NPC models, campfire/guitar props, seats, photo spots, wildlife models, tagged foliage, weather ParticleEmitters, Atmosphere/Clouds, and all music/ambience/voice assets must be assembled and tuned in Studio.
- The Social Hub guitar animation remains disabled until its asset ID is configured. Campfire visual effects require the CampfireEffect tag.
- Zone weather/audio depends on exact CurrentMountainZone values and CollectionService tags/attributes documented in src/server/README.md.
- The 20-player limit is a Creator Dashboard/Studio place setting. The server browser's constant is only a matching guard.
- Free Private Server price and Join Friend permissions are Roblox platform settings, not code.
- Group-owned experiences must configure trusted Config.AdminUserIds. User-owned experiences authorize only the immutable Creator UserId automatically.
- MessagingService, TextService, MemoryStore, TeleportService, DataStore schedule claims, and global event reconciliation require multi-server staging tests.
- Test touch controls, gamepad navigation, R6/R15 foot trails, six-player Group Emote, consent rejection, server capacity, wildlife pathfinding, audio routing, weather transitions, and low-end Android performance.

## Known implementation scope not completed by PR #17

These are already approved design systems but still need offline implementation or Studio assets:
- Mystery Journal UI and complete mystery registry (story Memory Fragment collection is separate).
- Final Mystery Journal world content still needs authoring: MysteryId entries, names/descriptions, original illustrations, and tagged trigger placement. The six-category, six-zone discovery framework, secure server-side content reveal, progress UI, and persistence are implemented.
- Achievement/Title system is implemented with the approved 18-category structure (6 Exploration, 6 Climbing Progress, 3 Lonely Soul & Lore, 2 Mystery Journal, 1 Summit Completion), persistent earned titles, equip/hide controls, and replicated overhead title display. The main HUD exists; the Title Collection panel displays unlock requirements.
- Photo Mode and Roblox CaptureService screenshot saving/local gallery browser are now implemented in `PhotoMode.client.lua`; pose/expressions, full visual-polish review, and device compatibility remain Studio gates.
- TextService-filtered Summit Memory Billboard is implemented with one session-fenced note per player, cross-server latest-note index, and owner edit/delete; multi-server and filter behavior remain staging gates.
- Revive and Trail Hint gameplay handlers are implemented with atomic inventory spending and durable pending-effect recovery. Revive uses a short post-death window and the existing checkpoint respawn pipeline; product IDs remain disabled pending staging tests.
- Global Top 100 speedrun leaderboard is now implemented as a derived OrderedDataStore projection and tagged physical board.
- Region selection UI, VIP nameplate/lounge, Aura Sanctuary, donation kiosks/anonymous display UX.
- Seasonal Base Camp decoration and free cosmetic reward grant logic. Event scheduling/announcements are implemented; seasonal art/rewards are not.
- Full final world art and final obstacle tuning.

## Follow-up audit correction

- Fixed a targeted scheduled-announcement claim race in `GlobalEventService.lua`: previously, any server could claim a schedule targeted at a different JobId, publish a payload filtered out by every server, and then mark the schedule delivered. The scheduler now only claims a server-targeted item when the current `game.JobId` matches its target. This is a source-level correction; multi-server behavior still requires staging validation.

## Merge recommendation

Keep PR #17 Draft and unmerged. Syntax CI is necessary but insufficient. Do not merge the parent chain or publish until Studio and staging gates pass.

## Follow-up implementation — Global Top 100 speedruns
- Added `SpeedrunLeaderboardService.lua` and `SpeedrunLeaderboardBoardService.lua`.
- Added the stable `MythicSummit_TopSpeedruns_v1` OrderedDataStore name and Bootstrap initialization.
- PlayerDataService reconciles saved personal bests on join and projects newly improved bests after the atomic expedition award. The profile record remains authoritative; leaderboard writes cannot regress a time.
- Acceptance bounds match the existing timed-run validation: 30 seconds minimum, 24 hours maximum, integer milliseconds only. Lower time sorts first.
- Source integration is committed. GitHub Actions Luau Syntax Validation run #332 completed successfully on the current branch head. Roblox Studio and live/staging DataStore behavior remain unverified.
- Ranked projection writes and board display are disabled by default through Config.SpeedrunLeaderboardEnabled. This is deliberate: the current sequential checkpoint/travel-time checks are not a complete anti-cheat system.
## Follow-up implementation — Photo Mode and Capture Gallery
- Added `src/client/PhotoMode.client.lua` with character-focus/free-scenery camera modes, orbit/tilt/zoom controls, and Natural/Warm/Dreamy/Monochrome local filters.
- Screenshot capture uses `CaptureService:TakeScreenshotCaptureAsync` and the Roblox-managed save prompt. The gallery requests read/upload permission and displays the current page of local Roblox Captures.
- No arbitrary device filesystem access, server-side image storage, or automatic upload to the experience is used.
- GitHub Actions Luau Syntax Validation run #337 completed successfully for the Photo Mode source. Roblox documents CaptureService as requiring the `Capture` capability; sandboxed script containers must grant it. User gallery permission is requested at runtime. Touch layout, image preview, and camera restoration still require Studio/device testing.
## Follow-up implementation — VIP nameplate and lounge
- Added `VIPService.lua` using the existing `MonetizationService.HasPass` entitlement cache; no new ownership trust is placed in client attributes.
- VIP nameplate is cosmetic. Lounge entry checks ownership server-side and teleports only to a tagged `VIPLoungeSpawn`; no movement, checkpoint, reward, or speedrun bonus is granted.
- The pass ID remains zero until configured, and the physical lounge/spawn tags require Studio setup.
## Follow-up implementation — Aura Sanctuary
- Added `AuraSanctuaryService.lua`: a tagged BasePart/ProximityPrompt opens the existing Aura Wardrobe through a server-validated RemoteEvent.
- Aura ownership and equipment remain in the existing `AuraService`; the Sanctuary introduces no duplicate unlock or purchase path.
- The physical Sanctuary prompt/props still require Studio assembly and interaction testing.
## Follow-up implementation — Core progress HUD
- Added `src/client/MythicHUD.client.lua` for Summit count, checkpoint progress/name, current zone, and the run timer driven by server-published `RunStartedAtUnix`.
- HUD auto-hides after 12 seconds of inactivity and preserves a small Show UI control after both automatic and explicit hiding.
- Journal, Achievement/Tracker, and Inventory buttons are not presented as functional yet; those systems remain separate implementation work.
## Follow-up implementation — Six-region Memory Journal
- `MemoryFragmentService` now publishes each of the six collected flags as player attributes after its session-fenced profile loads.
- Added `MysteryJournal.client.lua`, opened by the progress HUD Journal button. It shows six region entries, discovered/undiscovered state, aggregate progress, and The Lonely Soul epilogue status.
- This is the Memory Fragment journal foundation only. The full mystery registry, additional lore entries, and achievement tracker remain unimplemented.
## Follow-up implementation — Trail Hint and validation correction
- Trail Hint clue content is now server-only under `ServerStorage/MysteryHintContent`; Workspace hint points expose only a MysteryId, preventing clients from reading unearned clue text.
- The selected MysteryId is persisted in the consumable pending-effect record. Reconnect recovery therefore restores the same mystery clue rather than selecting a different nearby clue.
- Pending inventory recovery fails closed: the use control remains unavailable until the pending-effect list is read successfully.
- Luau Syntax Validation run #413 caught an extra `end` in the TrailHintService mystery-point loop. The parser block was corrected in commit `a33d0ca0eab334ec768fc4e6b18b5124116008fc`; run #416 compiled all repository Luau files successfully.
## Follow-up implementation — Mobile Aura performance
- Added `ParticleRateMultiplier` to the replicated Aura effect folder so client rendering can follow the same adaptive movement/zone state.
- Added `AuraVisualQuality.client.lua`: touch-first clients locally scale all replicated Aura particle rates to 55%; desktop/controller clients retain full authored rates.
- This is a visual-only client optimization. Device-specific particle budget and thermal/performance behavior still require Studio/device profiling.
## Final source validation snapshot
- Latest PR head Luau Syntax Validation run #480 passed: all repository Luau files compiled with the pinned compiler, including the achievement/title, Revive, and Mystery Journal source.
- This is syntax-only validation. No Roblox Studio engine, physics, animation, CaptureService, Marketplace, MessagingService, DataStore staging, multiplayer, or device-performance tests are represented by this result.

## Follow-up implementation — Achievements and Title Collection
- Added `AchievementTitleService.lua` with 18 achievements evaluated only from server-owned checkpoint, Summit, Memory Fragment, personal-best, Windrunner, and epilogue state.
- Added persistent `Achievements`, `OwnedTitles`, and `EquippedTitle` fields to the existing PlayerProfiles schema. Existing records receive safe defaults; no new DataStore or session fence is introduced.
- Added server-validated title equip/hide remotes, a mobile-friendly collection panel, and a replicated overhead title display.
- Achievement writes are serialized with PlayerDataService autosaves and skip already-unlocked IDs to avoid redundant DataStore writes.
- Mystery Journal-specific achievements are intentionally deferred until the full mystery registry is implemented; the current six Memory Fragment achievements do not claim those mystery milestones.

## Follow-up implementation — Safe-checkpoint Revive
- Added `ReviveService.lua` and `RevivePrompt.client.lua`. The server opens a 3.5-second post-death window only when the player has a Revive inventory balance.
- Use is server-validated and atomically consumes one inventory item. Character reload follows the normal Roblox respawn path; CheckpointService restores the last durable checkpoint.
- The pending-effect record is acknowledged only after a living character and checkpoint data are available. A successful rejoin reconciles an interrupted revive.
- `Config.ConsumableProducts` remains empty; automatic respawn race, checkpoint restoration, and crash/rejoin behavior still require staging/Studio validation.


## Follow-up implementation — Full Mystery Journal
- Added `MysteryDiscoveryService.lua` and `MysteryDiscoveryJournal.client.lua`; the existing six-fragment Lonely Soul Memory Journal remains separate.
- Implemented the six approved categories: Hidden Location, Ancient Artifact, Secret Passage, Environmental Secret, Lonely Soul Memory, and Easter Egg.
- Implemented six exact zones, per-zone/overall completion derived from registered entries, proximity or prompt discovery, and durable discovery state in the existing session-fenced PlayerProfiles record.
- Mystery names, descriptions, and illustration asset IDs live under ServerStorage. Locked entries return no identifying content and render as black silhouettes with question marks.
- 100% of all registered mysteries grants only the permanent cosmetic title `Master of Mysteries`. No category badges or gameplay rewards are granted.
- No arbitrary mystery count or mystery story content was invented. World entries, final descriptions, illustration assets, and Studio placement remain pending.


## Current approved achievement structure
- The registry contains exactly 18 achievements: six Exploration, six Climbing Progress, three Lonely Soul & Lore, two Mystery Journal, and one Summit Completion.
- Six Exploration milestones trigger on first reaching each zone's opening checkpoint; six Climbing Progress milestones trigger on each zone's final checkpoint. The three Lore milestones track first Memory Fragment, all six Memory Fragments, and epilogue completion. Mystery Journal milestones track first discovery and 100% completion; they grant no separate badge/title. First Summit is the single Summit Completion achievement.
- Achievement title rewards remain permanent and cosmetic. `Master of Mysteries` is a separate special title granted only for 100% of all registered mysteries.
