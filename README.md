# MYTHIC SUMMIT

**BEYOND THE SUMMIT**  
*Not Every Journey Is About Reaching the Top.*

A dreamy-cinematic extreme mountain climbing experience for Roblox, where challenging climbs, quiet exploration, and a hidden story meet.

## Brand identity
- **Game title:** MYTHIC SUMMIT
- **Subtitle:** BEYOND THE SUMMIT
- **Tagline:** Not Every Journey Is About Reaching the Top.
- **Story figure:** THE LONELY SOUL — a fictional, symbolic reflection of the world's creator within the game.
- **Developer identity:** THE CREATOR — a reserved title for the verified developer account, implemented through Roblox UserId validation.

The developer cameo is a fictional character in the game's narrative. It does not describe the real-world condition or fate of the developer.

## Project status
This repository is a development kit, not yet a playable Roblox place. Map assembly, Studio testing, asset configuration, and publishing require Roblox Studio on a supported PC.

## Design pillars
- Extreme but fair climbing with 18 sequential checkpoints.
- Six natural mountain zones with restrained fantasy accents.
- First-clear pacing target: 45–60 minutes, to be validated by playtests.
- Solo and opt-in Duo summit stories connected by Eternal Echo.
- Environmental storytelling that rewards curiosity without forcing players to stop speedrunning.
- Summit Memory Billboard with filtered, moderated player messages.
- Android, PC, and console; mobile performance is a first-class constraint.
- Server-authoritative progression and purchases. No pay-to-win advantages.

## World zones
1. Whispering Forest — checkpoints 1–3
2. Azure Falls — checkpoints 4–6
3. Forgotten Ridge — checkpoints 7–9
4. Frozen Reverie — checkpoints 10–12
5. Heaven's Edge — checkpoints 13–16
6. Celestial Summit — checkpoints 17–18 and summit finish

## Repository map
- `docs/`: design, map layout, obstacles, optimization, Studio workflow, monetization, rankings, and story setup.
- `src/server/`: server-side Luau modules.
- `src/client/`: client camera and UI prototypes.
- `studio/`: Roblox Studio assembly notes.
- `assets/`: asset sourcing and licensing notes.

## Development workflow
1. Read [GAME-DESIGN.md](GAME-DESIGN.md) and [ROADMAP.md](ROADMAP.md).
2. Follow [Roblox Studio setup](docs/roblox-studio-setup.md).
3. Build and test the route before enabling monetization.
4. Tag exactly 18 checkpoint parts with CheckpointId 1–18.
5. Test touch controls and server validation in a private Studio experience before publishing.

## Security and privacy
Never trust the client for summit counts, leaderboard writes, game-pass ownership, donation amounts, or region IDs. Do not collect GPS coordinates or street addresses. Players choose a broad public region voluntarily.
