# Server modules

Place the ModuleScripts and bootstrap Script directly in `ServerScriptService`. The repository source files are templates: create matching Roblox instances and paste the complete contents of each matching file. Do not put these modules in ReplicatedStorage.

## Required ModuleScripts
- Config
- ProfileSessionLease
- ProfileSessionCoordinator
- PlayerDataService
- AchievementTitleService
- SummitBadgeService
- CheckpointService
- SummitService
- LeaderboardService
- LeaderboardBoardService
- SpeedrunLeaderboardService
- SpeedrunLeaderboardBoardService
- RegionService
- RegionLeaderboardService
- MonetizationService
- DonationReceiptService
- DeveloperProductReceiptRouter
- DeveloperProductReceiptLedger
- ConsumableInventoryService
- TrailHintService
- ReviveService
- ConsumableReceiptService
- RewardedAuraReceiptService
- SummitStoryService
- AuraConfig
- AuraPurchaseService
- AuraEffects
- AuraService
- AuraZoneService
- AuraSanctuaryService
- MemoryFragmentService
- MysteryDiscoveryService
- SummitMemoryBillboardService
- DonorHallOfFameService
- ObstacleMotionService
- SocialInteractionService
- WorldAtmosphereService
- SocialHubService
- AmbientWildlifeService
- GlobalEventService
- ServerBrowserService
- WorldAudioCueService
- AudioSettingsService
- WindrunnerBootsService

Create `Bootstrap.server.lua` as a normal Script directly inside ServerScriptService. It initializes the session coordinator first, registers all service flush barriers, then initializes player services. The product router and all configured product-family handlers are registered before the router is activated.

## Required tags and attributes
- Checkpoint BaseParts: CollectionService tag `Checkpoint`, integer attribute `CheckpointId` from 1 to 18.
- Summit finish BasePart: tag `SummitFinish`.
- Physical global summit board BasePart: tag `TopSummitsBoard`.
- Physical global Top 100 speedrun board BasePart: tag `TopSpeedrunBoard`.
- Summit Memory Billboard BasePart: tag `SummitMemoryBoard` and add a ProximityPrompt.
- VIP lounge entrance BasePart: tag `VIPLoungeEntrance` and add a ProximityPrompt; tag one destination BasePart inside the lounge as `VIPLoungeSpawn`.
- Mystery-only hint locations: tag a BasePart with `MysteryHintPoint` and set its string attribute `MysteryId`. Add a server-only StringValue with the same name under `ServerStorage/MysteryHintContent`; its value is the clue text (1–240 characters). Never store clue text in Workspace attributes or tag normal route obstacles/checkpoints.
- Donor Hall of Fame sign BasePart: tag `DonorHallOfFame`.
- Dynamic obstacle BaseParts: tag `MovingObstacle`, `RotatingObstacle`, or `CollapsingObstacle` with the attributes documented below.
- Aura zone-volume BaseParts: tag `AuraZone`, string attribute `ZoneName`, `CanTouch = true`, anchored and non-collidable.
- Aura Sanctuary interaction BasePart: tag `AuraSanctuary` and add a ProximityPrompt.
- Memory Fragment BaseParts: tag `MemoryFragment`, valid `FragmentId`, and a ProximityPrompt.
- Mystery discovery BaseParts: tag `MysteryDiscovery`; set `MysteryId`, `MysteryZone` (one of six exact zone names), `MysteryCategory` (one of six approved categories), and `DiscoveryMode` (`Proximity` or `Interact`). `Interact` requires a ProximityPrompt; `Proximity` requires a touch-enabled trigger part.
- The Waiting Place epilogue trigger: tag `LonelySoulEpilogue` and a ProximityPrompt.

## Data safety architecture
- `ProfileSessionCoordinator` acquires a per-player cross-server lease before any player-scoped data service loads.
- The coordinator fences PlayerProfiles, Checkpoints, AuraProfiles, MemoryFragments, SummitMemories, Regions, and ConsumableInventory on every join. It additionally fences all 17 DonationReceipts v2 keys whenever at least one donation product is enabled; with the current empty donation allowlist, those 17 writes are skipped.
- Player-scoped writes must retain the exact active generation in their `UpdateAsync` callback. Do not add direct writes that bypass this contract.
- Checkpoints migrate legacy numeric values to versioned records and persist an `ExpeditionId`.
- Summit awards use `LastAwardedExpeditionId` to prevent duplicate awards when the same expedition retries after an interrupted checkpoint reset.
- Flush barriers run before token-checked lease release. If a flush fails, the lease is abandoned locally and allowed to expire; another server must not take over early.
- Keep DataStore names stable after release.

## Configuration before testing
- Set `Config.Badges.FirstSummit` to the enabled First Summit badge ID after creating the experience badge.
- Set actual Game Pass IDs in `Config.GamePasses`; `Aura` is the Premium Aura bundle.
- Set `Config.MythicGamePasses.EternalCosmos`, `SeraphimRequiem`, and `GenesisOverlord` to their individual Game Pass IDs.
- Add Developer Product IDs mapped to the exact Robux values in `Config.DonationProducts`.
- Do not add a paid Radio pass; Radio monetization was intentionally removed.
- Never leave placeholder IDs in a public release. A zero FirstSummit badge ID intentionally disables badge requests.

## Aura and story setup
- Add `AuraWardrobe.client.lua` to StarterPlayerScripts.
- The Aura service creates `ReplicatedStorage.AuraRemotes` automatically.
- Premium Game Pass unlocks all eight Premium Auras. Three individual Mythic Game Passes unlock the first three Mythics. Beyond the Summit is a server-only story reward.
- Free Aura milestones are based on lifetime Summits; exact values are in AuraConfig.
- For zone adaptation, use exactly: Base Camp, Whispering Forest, Azure Falls, Forgotten Ridge, Frozen Reverie, Heaven's Edge, Celestial Summit.
- Each Memory Fragment must use one of the six supported FragmentId values in MemoryFragmentService.
- `AuraService.GrantAura(player, "beyond_the_summit")` is a server-only reward hook. Never call it from a client remote.

## Studio validation still required
This branch is source-integrated but not release-verified. Roblox Studio execution, Roblox-aware type analysis, live DataStore access, two-server contention, shutdown flush, timed-run behavior, badge delivery, touch controls, and mobile performance have not yet been tested. Use `docs/profile-session-lease.md` before any public release. The Studio-specific checklist is supplied by the separate world blockout PR.


### Interactive obstacle attributes
- `MovingObstacle`: set Vector3 `TravelOffset`; optional `TravelTime` (seconds).
- `RotatingObstacle`: optional string `RotationAxis` (X/Y/Z), numeric `RotationDegrees`, and `RotationTime`.
- `CollapsingObstacle`: optional numeric `CollapseDelay` and `ResetDelay`; a player touch triggers a warning, temporary collision disable, and restoration.

The server controller clamps timing and angle values to safe ranges. The generator's values are first-pass tuning and must be playtested.


## Installation sequence
1. Create a separate ModuleScript in ServerScriptService for every item in the Required ModuleScripts list. Names must match exactly because Bootstrap uses sibling `require(script.Parent.Name)` references.
2. Paste each repository file's complete contents into its matching ModuleScript. Keep Config and all services server-only.
3. Create a normal Script named `Bootstrap.server.lua` directly under ServerScriptService and paste the repository bootstrap file.
4. Add `AuraWardrobe.client.lua` to StarterPlayerScripts as a LocalScript.
5. Add `CheckpointStatus.client.lua`, `TitleCollection.client.lua`, `MysteryDiscoveryJournal.client.lua`, and `RevivePrompt.client.lua` to StarterPlayerScripts as LocalScripts.
6. Run the world generator once from Studio's Command Bar. Confirm the generated tags and attributes in CollectionService.
7. In a separate test experience, enable Studio API access and test DataStores with test accounts. Do not test against live player progress.
8. Configure real Game Pass and donation product IDs only after the purchase model is finalized. Placeholder zero IDs intentionally disable those purchase paths.


## Consumable service setup
- Keep `ConsumableInventoryService`, `ConsumableReceiptService`, `DeveloperProductReceiptLedger`, and `DeveloperProductReceiptRouter` as server-only ModuleScripts in ServerScriptService.
- Configure product IDs only in `Config.ConsumableProducts` after creating test Developer Products in a separate staging experience.
- The inventory API's `Consume(player, itemId, useId)` is server-only and returns `(success, newlyConsumed)`. It atomically decrements one balance, records the use ID, and creates a durable pending-effect intent. Reuse the same unique use ID for retries.
- `GetPendingEffects(player)` returns unacknowledged effects after reconnect. The server must apply each action idempotently, then call `CompleteEffect(player, itemId, useId)`. A replay returns `(true, false)` and must not decrement again; recover the effect only if its pending intent still exists.
- Trail Hint is a server-validated mystery-only clue with a durable 10-minute effect. Revive is available only during a 3.5-second death window, consumes one inventory item, and reloads the character through the existing checkpoint restoration pipeline. Both remain disabled for purchases until product IDs are configured and staging recovery tests pass.


## Checkpoint integrity
- Checkpoint activation now requires the next sequential ID, a server-observed minimum travel interval based on segment distance, and the character root to be close to the checkpoint part.
- Respawning resets the traversal timer. Summit completion requires a short interval after checkpoint 18.
- These checks deter instant checkpoint teleports; they are not a complete anti-cheat system. Add server-validated obstacle completion tokens before relying on competitive progression integrity.
- Install CheckpointStatus.client.lua in StarterPlayerScripts to display save confirmations and progression/save errors.


## Social interaction and living world
- Install `SocialInteraction.client.lua`, `WorldAtmosphere.client.lua`, `PhotoMode.client.lua`, `TitleCollection.client.lua`, `MysteryDiscoveryJournal.client.lua`, and `RevivePrompt.client.lua` as LocalScripts in StarterPlayerScripts.
- `SocialInteractionService` creates `ReplicatedStorage.MythicSocialRemotes` and validates emote requests, group membership, proximity, and interaction consent on the server.
- Group Emote is limited to six players. Direct interactions require a nearby target to accept. No party system or custom friend/profile system is added.
- The 20 emote and paired interaction animation IDs are intentionally zero placeholders in `SocialInteractionService.lua`. Upload approved animations in Studio and replace IDs before expecting animation playback.
- `WorldAtmosphereService` owns a server clock and per-zone weather attributes. Its cycle/transition durations are provisional tuning defaults, not tested final pacing.
- Studio-authored anchored, non-collidable foliage can use the `WindAnimated` tag with optional numeric `WindAmplitude` and `WindFrequency` attributes. Weather ParticleEmitters use the `WeatherEmitter` tag, `WeatherKind` string attribute, and optional `BaseRate` number.
- Optional audio layers can use `AudioQualityMedium` or `AudioQualityHigh` tags. The client volume groups and quality presets are local presentation only; they do not change gameplay or server audio.
- Add original, approved audio and animation assets before release. No placeholder IDs are playable assets.


## Base Camp Social Hub and wildlife
- Tag informational NPC Models with `BaseCampNPC`; set `NPCName` and `NPCRole` to one of `MountainKeeper`, `MountainGuide`, `EquipmentManager`, or `CampCaretaker`.
- Tag activity Parts/Models with `SocialHubInteractable` and set `ActivityType` to `Campfire`, `Guitar`, `Seat`, or `PhotoSpot`.
- Seat activities require a real Seat descendant or a Seat-tagged instance. Guitar animation remains disabled until `GUITAR_ANIMATION_ID` is configured with an approved asset.
- NPCs are static informational guides only: no questline, personal story, schedule, player profile, or friend system.
- Tag ambient animal Models with `AmbientWildlife`. Each needs a Humanoid and HumanoidRootPart (or PrimaryPart). Optional attributes: `WanderRadius` (8–60), `WanderSpeed` (3–12), `ActiveAtNight`, `ActiveInDay`, `ZoneName`, and `RequiredWeather`.
- Wildlife behavior is ambient only. Do not add feeding, capture, inventory, or quest prompts to these models.


## Global announcements, live events, and server browser
- `GlobalEventService` uses MessagingService for cross-server delivery and DataStore for scheduled announcements/current event state. It filters announcement text with TextService before broadcast.
- Only the user CreatorId is authorized automatically for user-owned experiences. For group-owned experiences, populate `Config.AdminUserIds` with trusted moderator UserIds; leave it empty until approved.
- Announcement targets: all servers (including private), public servers only, or one exact server JobId. Client remotes cannot publish; every action is checked server-side.
- Scheduled announcements are claimed with an expiring lease. Delivery is at-least-once across failure boundaries; clients deduplicate message IDs per server session.
- Live event milestones are generated from durable StartAt/EndAt state. Event themes and reward cosmetics still require Studio assets and configured event content.
- `ServerBrowserService` publishes only public servers to a MemoryStore sorted map, expires stale entries, and validates a selected JobId again before teleporting. Private server IDs/codes are never listed or exposed.
- Target capacity is 20. Set the actual maximum player count in Creator Dashboard/Studio; the server browser's 20-player check is a matching guard, not a place-capacity setting.
- Free Private Server pricing and Join Friend permissions are Creator Dashboard/Roblox platform settings, not Lua code. Roblox handles connection recovery while disconnected; saved checkpoints and profile recovery restore progress after a successful rejoin.


## Music cue triggers and audio assets
- Tag selected important obstacle trigger Parts with `MusicCueTrigger`, set `CueName=Obstacle`, and optionally set `CueDuration` (5–90 seconds).
- Checkpoints 17–18 activate the SummitApproach cue. Summit story sets LonelySoul; Memory Fragment discovery sets Discovery. Story completion and cue timeout restore the appropriate zone/summit music.
- Tag Sound instances with `MythicAudio`. Set `ZoneName` to one exact zone name or `*`; set `AudioKind` to `BackgroundMusic`, `AmbientSound`, `SoundEffects`, or `CharacterVoice`. Optional attributes: `WeatherKind`, `TimeOfDay` (Day/Night), `CueName`, and `MythicBaseVolume`.
- Optional low/medium/high layers use `AudioQualityMedium` and `AudioQualityHigh` tags. Upload original tracks and sound effects; no audio asset IDs are supplied by this code.


## Persistent audio preferences
- `AudioSettingsService` stores Background Music, Ambient Sound, Sound Effects, Character Voice volumes, and Low/Medium/High quality choice inside the existing session-fenced PlayerProfiles record.
- The client uses the service's Get/Save remotes; it never writes directly to DataStore.
- Existing profiles migrate through defaults (100% volume, High quality) without a new DataStore or extra join fence.


## Windrunner Boots
- `WindrunnerBootsService` grants every player a free Tool named `Windrunner Boots` in Backpack/StarterGear. The Tool has no Handle or avatar shoe mesh.
- Select/hold the Tool and activate it to toggle the permanent +10% WalkSpeed modifier. It starts unequipped; the player selects the Tool and taps to equip, then taps again while holding it to unequip. There is no cooldown.
- Foot wind trails are generated locally on R6/R15 leg parts while moving. No shoe model is attached.
- Personal-best eligibility is tied to the +10% baseline: if boots are disabled after a timed run starts, that run cannot submit a PB even if boots are re-equipped later. A fresh expedition can qualify again.
- Test Tool activation on touch, keyboard, and gamepad; confirm the inventory icon does not block other mobile UI.

- Tag Base Camp fire ParticleEmitters, PointLights, and Fire instances with CampfireEffect; the client enables them at night and disables them during the day.
- Guitar audio can use a MythicAudio Sound tagged with CueName=CampGuitar and ZoneName=Base Camp; the cue duration increases when more players gather near the guitar.

- Guitar activity sets a short shared Base Camp music cue; the cue lasts longer when more players are near the guitar. Its duration is a tuning default and should be playtested.

## Global Top 100 speedrun leaderboard
- Add SpeedrunLeaderboardService and SpeedrunLeaderboardBoardService as server-only ModuleScripts; Bootstrap initializes the board service.
- Tag a physical Workspace BasePart with `TopSpeedrunBoard` to render the global Top 100.
- PlayerProfiles remains the source of truth for personal bests. The OrderedDataStore is a derived projection, reconciled on join and updated after a valid PB.
- Lower time is better. Only validated runs from 30 seconds through 24 hours are accepted; zero and invalid values never appear. A player's projection only improves and cannot be overwritten by a slower run.
- `Config.SpeedrunLeaderboardEnabled` defaults to `false`. Do not enable it until server-side route-integrity validation and exploit-resistance tests pass in staging; current checkpoint travel gates deter simple teleports but are not a complete anti-cheat proof.
- The Top 100 board refreshes every 60 seconds. Username lookup is cached per server. If DataStore reads fail, the board shows an unavailable state rather than stale fabricated results.
- Studio/staging must validate OrderedDataStore ascending order, tie behavior, API budget, 100-row scrolling, and leaderboard projection recovery after a failed write.
## Summit Memory Billboard
- Install `SummitMemoryBillboardService` as a server-only ModuleScript and `SummitMemoryBillboard.client.lua` as a LocalScript in StarterPlayerScripts.
- Tag one or more physical BaseParts with `SummitMemoryBoard` and add a ProximityPrompt. The prompt opens the mobile-friendly note editor and latest-memory list.
- Each player has one editable note, limited to 180 UTF-8 characters. Server-side TextService filtering uses the broadcast-safe result before persistence or public display; filter failures fail closed.
- Notes are stored per user in the session-fenced SummitMemories DataStore. The global OrderedDataStore is only a latest-note discovery index; note text is never stored in the index.
- Players can edit or delete their own note. The board lists up to 20 latest notes. All notes are public to players in the experience; do not enter personal or sensitive information.
- Studio/staging must validate TextService filtering, cross-server visibility, simultaneous edits, delete/save races, DataStore outages, and mobile UI.
## VIP nameplate and lounge
- `VIPService` uses `MonetizationService.HasPass(player, "VIP")`; clients cannot self-assign VIP attributes or teleport into the lounge.
- VIP players receive a small cosmetic nameplate. The lounge entrance prompt checks ownership again on the server and only then moves the character to a tagged `VIPLoungeSpawn` part.
- VIP is cosmetic/social access only; it does not change movement, checkpoint rules, rewards, or speedrun eligibility.
- Set `Config.GamePasses.VIP` to the real pass ID only after the purchase setup is ready. A zero ID keeps purchase prompting disabled.
## Aura Sanctuary
- `AuraSanctuaryService` opens the existing Aura Wardrobe when a player interacts with a tagged `AuraSanctuary` BasePart and its ProximityPrompt.
- Aura ownership, entitlement checks, and equip persistence remain server-authoritative in `AuraService`; the Sanctuary adds no extra unlocks or gameplay advantages.
## Trail Hint consumable
- Install `TrailHintService` as a server-only ModuleScript and `TrailHint.client.lua` as a LocalScript in StarterPlayerScripts.
- A player can consume one Trail Hint only when within 85 studs of a developer-tagged `MysteryHintPoint`. The server selects the nearest valid mystery clue; clue text is loaded from ServerStorage so clients cannot inspect future hints.
- The clue is shown for 10 minutes. Normal checkpoints and route obstacles are deliberately excluded. An active hint prevents stacking another hint.
- Consumption uses `ConsumableInventoryService.Consume` with a server-generated use ID and persisted MysteryId metadata; pending effects are retried after reconnect against the original mystery target and acknowledged only after the effect is applied or expires.

## Achievements and title collection
- Install `AchievementTitleService` as a server ModuleScript and initialize it through Bootstrap. Install `TitleCollection.client.lua` in StarterPlayerScripts.
- Eighteen achievements are evaluated from server-owned checkpoint, Summit, Memory Fragment, personal-best, Windrunner, and epilogue state. There are no client-submitted progress counters.
- Achievement unlocks and title ownership are stored in the existing session-fenced PlayerProfiles record; no additional DataStore or lease fence is introduced.
- Players may equip one earned title or choose the empty title to hide it. The server verifies ownership before saving selection.
- Achievement names and rewards are free progression cosmetics. They do not modify movement, checkpoint access, Summit rewards, or ranked eligibility.


## Revive setup
- Install `ReviveService` as a server ModuleScript and `RevivePrompt.client.lua` as a LocalScript in StarterPlayerScripts.
- Revive can only be requested while the server has opened the short post-death window and the player has an inventory balance. The server consumes the item atomically and calls the normal character respawn pipeline.
- CheckpointService restores the last durable checkpoint; Revive never grants a checkpoint skip, extra Summit, or ranked advantage.
- The consumed-effect journal is acknowledged only after a live character and checkpoint data are ready. A pending revive is reconciled after a successful rejoin.
- Keep `Config.ConsumableProducts.revive` empty until Studio validates death-window timing, manual respawn behavior, simultaneous auto-respawn timing, checkpoint restoration, and crash/rejoin recovery.


## Full Mystery Journal registry
- Install `MysteryDiscoveryService` as a server ModuleScript and `MysteryDiscoveryJournal.client.lua` as a LocalScript in StarterPlayerScripts. The existing `MysteryJournal.client.lua` remains the separate six-fragment Lonely Soul Memory Journal.
- Add a Folder named `MysteryDiscoveryContent` under ServerStorage. For every unique MysteryId, add a Folder named exactly that ID with StringValues `Name`, `Description`, and `Illustration`. Illustration must be a valid `rbxassetid://[digits]` image asset. Content remains server-only until discovered.
- Exact zones: Whispering Forest, Azure Falls, Forgotten Ridge, Frozen Reverie, Heaven's Edge, Celestial Summit.
- Exact categories: Hidden Location, Ancient Artifact, Secret Passage, Environmental Secret, Lonely Soul Memory, Easter Egg.
- DiscoveryMode `Proximity` uses a hidden, anchored, non-collidable, CanTouch BasePart; `Interact` uses a BasePart with a ProximityPrompt. Server checks player distance and records each MysteryId once.
- Per-zone and overall completion are calculated from the mystery entries actually registered in the world. No unapproved fixed number of mysteries per zone is assumed.
- Locked entries expose only their category and a black silhouette/question mark. Name, description, and illustration are returned only after discovery.
- The only Mystery Journal reward is the permanent cosmetic title `Master of Mysteries`, granted at 100% across all registered mysteries. No category badges or gameplay rewards are granted.
- Final discovery names, descriptions, illustrations, world placements, and total counts are content-authoring work; do not invent them in code. Keep the registry stable before launch so 100% completion remains meaningful.
