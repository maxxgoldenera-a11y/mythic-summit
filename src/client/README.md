# Client scripts

Client scripts belong in StarterPlayerScripts or StarterGui. Keep client responsibilities to camera, input presentation, local summit cinematic, cosmetic selection UI, and sound controls.

Do not let client scripts award summit counts, grant purchases, set donation amounts, decide game-pass ownership, or write leaderboard scores. Request server actions through validated RemoteEvents and treat server responses as authoritative.

## Aura
Install `AuraWardrobe.client.lua` as a LocalScript in StarterPlayerScripts. It creates the wardrobe UI, local preview, and per-viewer quality controls. The server replicates equipped Aura effects to all players. Interacting with a tagged Aura Sanctuary opens this same wardrobe; the sanctuary does not grant extra ownership or gameplay advantages.

## Checkpoint status
Install CheckpointStatus.client.lua as a LocalScript in StarterPlayerScripts. It displays short, non-blocking confirmations for saved checkpoints and server-side progression/save errors. Checkpoint decisions remain server-authoritative.

## Social and world presentation
- Install `SocialInteraction.client.lua` in StarterPlayerScripts for the mobile-friendly Emotes / Interact / Group UI and accept/decline prompts.
- Install `WorldAtmosphere.client.lua` in StarterPlayerScripts for per-zone weather presentation, tagged foliage sway, audio groups, and local quality controls.
- Native Roblox emotes remain available. Custom emote and paired-interaction playback stays unavailable until valid uploaded animation IDs are configured in the server service.
- Audio preferences are saved in the player profile and restored on rejoin; visual/audio behavior still requires Studio verification.

## Base Camp Social Hub
- Install `SocialHub.client.lua` in StarterPlayerScripts for informational NPC dialogue and activity feedback.
- NPC dialogue is delivered by the server after a proximity prompt. Keep it informational; no questline or schedule system is included.

## Global events and server browser
- Install `GlobalEvents.client.lua` and `ServerBrowser.client.lua` in StarterPlayerScripts.
- The announcement banner is non-blocking. Admin publishing is performed through the server-authorized `MythicEventRemotes.AdminAction` RemoteFunction; a creator-facing control panel is still needed if not using a trusted in-game admin console.
- The public server browser lists only public instances. Private server discovery and invitation remain Roblox-native.

## Photo Mode and Gallery
- Install `PhotoMode.client.lua` as a LocalScript in StarterPlayerScripts.
- Photo Mode provides character focus/free-scene framing, orbit/tilt/zoom controls, four local color filters, and Roblox CaptureService screenshot saving.
- The gallery requests the player's Roblox Captures permission and supports paginated browsing of locally saved screenshots. Capture files remain in Roblox-managed local storage; the experience does not write arbitrary device files or upload images to its own servers.
- CaptureService availability, gallery permissions, touch layout, and camera restoration must be verified on supported mobile/PC clients in Studio.

## Summit Memory Billboard
- Install `SummitMemoryBillboard.client.lua` in StarterPlayerScripts.
- Interacting with a tagged Summit Memory Billboard opens the editor and latest public notes. Players can edit or delete their own single note.
- All submitted text is filtered by TextService on the server. The board is public; users should not submit personal or sensitive information.

## Trail Hint and Revive
- Install `TrailHint.client.lua` and `RevivePrompt.client.lua` in StarterPlayerScripts.
- Trail Hint only reveals server-authored clues for mysteries and shows the 10-minute expiry. The client cannot select a clue or submit clue text.
- Revive appears only during the server-controlled post-death window and requests a safe-checkpoint recovery; it cannot skip checkpoints.

## Main progress HUD
- Install `MythicHUD.client.lua` in StarterPlayerScripts.
- Displays Summit count, checkpoint progress/name, current zone, and server-started run timer. It auto-hides after 12 seconds of inactivity and retains a Show UI control; the user can explicitly hide it.
- The HUD opens the six-fragment Memory Journal, the full six-zone Mystery Journal, the Achievements & Titles collection, and the Inventory panel through local BindableEvent signals.

## Inventory
- Install `Inventory.client.lua` in StarterPlayerScripts alongside `MythicHUD.client.lua`.
- The panel displays server-published Revive and Trail Hint balances. It is intentionally read-only: Trail Hint and Revive continue to use their dedicated contextual controls and server-validated handlers.
- A dash indicates the balance has not loaded; it is not treated as zero. The panel does not grant items, spend items, or expose purchase controls.

## Memory Journal
- Install `MysteryJournal.client.lua` in StarterPlayerScripts alongside `MythicHUD.client.lua`.
- The HUD Memories button opens the six-region Memory Journal backed by server-published Memory Fragment attributes. It shows discovered/undiscovered status and The Lonely Soul epilogue status.
- This is separate from the full Mystery Journal.

## Full Mystery Journal
- Install `MysteryDiscoveryJournal.client.lua` in StarterPlayerScripts alongside `MythicHUD.client.lua`.
- The Mysteries button opens six-zone discovery progress, category filters, silhouettes for undiscovered entries, and revealed content after server-confirmed discovery.

## Achievements and Title Collection
- Install `TitleCollection.client.lua` in StarterPlayerScripts alongside `MythicHUD.client.lua`.
- The Achievements button opens the 18-entry server-authoritative achievement list and the separate Master of Mysteries title. Earned titles can be equipped or hidden; the server validates ownership and persists selection.

## Adaptive Aura particle quality
- Install `AuraVisualQuality.client.lua` in StarterPlayerScripts.
- Touch-first devices locally render replicated Aura particles at 55% of the server-selected adaptive rate. Desktop/controller clients retain the authored rates.
- This is a client-only visual budget adjustment; it does not alter Aura ownership, progression, or server gameplay.
