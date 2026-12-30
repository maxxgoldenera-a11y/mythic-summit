# Game Design — MYTHIC SUMMIT

**BEYOND THE SUMMIT**  
*Not Every Journey Is About Reaching the Top.*

## Experience
A challenging mountain-climbing obby with cinematic atmosphere, clear obstacle language, and reliable checkpoints. Players spawn directly into the world; UI stays minimal and the mountain remains the focus.

MYTHIC SUMMIT should work on two levels: a demanding climb for players who enjoy mastering obstacles, and an explorable world for players who want to discover its atmosphere and story. Neither playstyle should invalidate the other.

## Visual direction
Dreamy Cinematic: misty distance, soft dawn/late-afternoon light, natural rock and forest silhouettes, restrained magical details. Keep play surfaces readable; effects must not hide edges or landing targets.

## Zones and checkpoints
1. **Whispering Forest (1–3)** — Forest Trail, Fallen Timber, Forest Camp.
2. **Azure Falls (4–6)** — River Stones, Hanging Bridge, Upper Falls.
3. **Forgotten Ridge (7–9)** — Ruined Gate, Pillar Run, Broken Archive.
4. **Frozen Reverie (10–12)** — Ice Cavern, Frozen Steps, Glacier Rest.
5. **Heaven's Edge (13–16)** — Windward Ledge, Sky Bridges, Needle Ascent, Last Refuge; the hardest zone.
6. **Celestial Summit (17–18)** — Cloud Gate, Eternal Echo, and the final ascent.

Base Camp is the spawn and is not counted as a checkpoint. The first-clear duration target is 45–60 minutes and must be measured in playtests.

## Difficulty contract
Extreme means demanding execution, not arbitrary punishment:
- Show landing targets and obstacle patterns.
- Use consistent collision and timing.
- Preserve camera clearance and touch-control reach.
- Avoid invisible hazards and random unavoidable failures.
- Place checkpoints sequentially after meaningful sections.
- Make failure recovery reasonable; Heaven's Edge must not require replaying several cleared sections.
- No paid item may be required to complete the route.

## Narrative identity
- **THE LONELY SOUL** is a fictional, symbolic reflection of the developer within the world, not a separate real-world identity.
- The character's story is revealed gradually through environmental clues, memory fragments, and optional encounters.
- Players should first become curious about and attached to the mountain before learning the tragedy behind its creator.
- Keep the story optional: exploration enriches the climb but never blocks ordinary completion or speedrunning.
- **THE CREATOR** is the proposed exclusive developer title. Validate the developer by immutable Roblox UserId on the server; never grant it based only on a display name or username.

## Story modes
- **Solo — The Last Light:** reflective adventure, mystery, and self-discovery.
- **Duo — Two Souls, One Horizon:** a gentle, dreamy shared story for two consenting players; friends or partners may choose it.
- Both stories connect to the shared Eternal Echo lore.
- Duo is opt-in and requires both players to accept. Other players continue normally.
- Both stories are skippable and local to participants.

## Summit moment
After server-confirmed route completion, present a story choice. Reveal the panorama, play the selected cinematic, then show completion time and summit statistics. The Summit Memory Billboard is a separate moderated social feature. Do not interrupt players with purchase prompts during the sequence.

## Progression and monetization boundaries
- Main Aura catalog: 12 Free, 8 Premium, and 4 Mythic; cosmetics never alter movement, checkpoint access, or obstacle difficulty.
- Beyond the Summit is earned through the six-fragment story epilogue.
- A separate Rewarded Ad Aura named **Thunderstorm** is approved outside the 24-Aura main catalog: permanent, cosmetic-only, blue-white electricity surrounding the avatar. Its receipt handler remains dormant; no ad presentation or access flow is enabled.
- Revive and Trail Hint are optional consumables. Their gameplay effects must be clear, server-authoritative, and never required to complete the mountain.

## Movement equipment
- **Windrunner Boots** are free and automatically available to every player in their inventory.
- They are available from the start but not auto-equipped. Select/hold the Tool and tap to equip; tap again while holding it to unequip. While equipped, they provide a permanent +10% WalkSpeed modifier, with no cooldown and no jump-height bonus.
- The Tool is an inventory icon only. No shoe mesh is attached to the avatar; restrained wind trails appear around the feet while moving.
- Every speedrun baseline assumes Windrunner Boots are equipped. A run that disables the boots after timing begins is ineligible for a personal best.
- Boots are optional for progression and never bypass obstacles.

## Personal-best timing
- A timed run starts only on a fresh Base Camp expedition, after the server observes the player deliberately moving away from spawn.
- Dying and respawning during that same server run does not reset the run timer, but it does reset the checkpoint travel gate.
- Rejoining at a saved checkpoint can still complete the expedition, but that partial run cannot submit a personal best.
- The personal-best duration is stored atomically with the expedition's idempotent Summit receipt. Every eligible run uses the +10% Windrunner Boots baseline. The global Top 100 leaderboard is implemented but remains disabled until server-side route-integrity validation passes in staging.
- Donations support the experience and must not grant gameplay advantages.


## Social interaction and Base Camp
- Built-in Roblox emotes remain available alongside 20 free MYTHIC SUMMIT emotes across Greeting & Social, Celebration, Adventure, Relaxation, and Group Interaction.
- Group Emote supports up to six players. There is no Party System.
- Nearby player interactions: High Five, Handshake, Wave, Fist Bump, and Friendly Greeting. Every interaction requires the other player to accept.
- No custom Player Profile or custom Friend System; use Roblox's built-in friend and privacy controls.
- Base Camp Social Hub includes an optional campfire gathering, guitar activity, interactive seating, and a photo gathering area.
- Base Camp NPCs are informational only: Mountain Keeper, Mountain Guide, Equipment Manager, and Camp Caretaker. No NPC questlines, personal story arcs, or schedules.

## Living world and audio
- Day/night, dynamic weather, and wind apply to Base Camp and all six zones. Weather changes gradually and each zone retains its own weather identity.
- Wind moves only non-collidable foliage and atmospheric effects; it never changes obstacle physics or route safety.
- Ambient wildlife is scenery only. Players can observe and photograph animals but cannot feed, capture, or quest with them.
- Each zone has distinct ambient sound and original background music. Soundtrack cues react to important obstacles, summit approach, Lonely Soul story scenes, and Memory Fragment discovery.
- Audio settings are separate for Background Music, Ambient Sound, Sound Effects, and Character Voice, with Low/Medium/High optional audio-layer quality. Preferences persist in the player profile.

## Multiplayer and live events
- Target capacity is 20 players per server. Use Roblox-native Join Friend and privacy settings.
- Private Servers should be free where the Creator Dashboard permits a zero-Robux price. Private server codes are never exposed through the custom public Server Browser.
- No region selector; Roblox matchmaking chooses server region.
- Public Server Browser lists available public instances. Roblox-native Private Server discovery remains separate.
- Reconnection is platform-managed. Persisted profile/checkpoint recovery restores progress after the player successfully rejoins.
- Creator-authorized announcements can target all servers (including private), public servers, or one exact server. Scheduled announcements and global Live Event milestones use server messaging and durable state.
- Seasonal themes: Winter, Summer, Anniversary, Spring, and Autumn. Each can decorate Base Camp and grant free permanent cosmetics of equal status. No rarity tiers, Event Journal, or seasonal mini-games.
