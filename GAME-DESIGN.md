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
- A separate Rewarded Ad Aura is planned outside the 24-Aura main catalog. It must be permanent, cosmetic-only, and granted only after a verified rewarded-video receipt. Its identity is not yet approved.
- Revive and Trail Hint are optional consumables. Their gameplay effects must be clear, server-authoritative, and never required to complete the mountain.

## Movement equipment
- **Windrunner Boots** are an earnable Feet-slot equipment item. The boots remain an inventory icon only and are not attached to or rendered on the avatar.
- While equipped, the avatar receives a restrained wind effect around the feet; it is subtle while idle and becomes visible during movement. No shoe mesh is shown, preserving the player's outfit.
- Initial movement modifier proposal: +10% WalkSpeed, with no jump-height bonus. This must be balanced and server-controlled before implementation.
- Windrunner Boots are not a paid requirement and do not bypass obstacles. Speedrun timing/leaderboard categories must be decided before this modifier is allowed to affect ranked records.

## Personal-best timing
- A timed run starts only on a fresh Base Camp expedition, after the server observes the player deliberately moving away from spawn.
- Dying and respawning during that same server run does not reset the run timer, but it does reset the checkpoint travel gate.
- Rejoining at a saved checkpoint can still complete the expedition, but that partial run cannot submit a personal best.
- The personal-best duration is stored atomically with the expedition's idempotent Summit receipt. A global ranked board is not enabled until movement-modifier categories and route validation are finalized.
- Donations support the experience and must not grant gameplay advantages.
