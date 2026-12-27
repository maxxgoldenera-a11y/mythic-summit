# MYTHIC SUMMIT

A dreamy-cinematic extreme mountain climbing experience for Roblox.

## Project status
This repository contains the design and starter development kit. It is **not yet a playable Roblox place**. Map assembly, Studio testing, asset configuration, and publishing require Roblox Studio on a supported PC.

## Design pillars
- Extreme but fair climbing; checkpoints remain available.
- Natural mountain forms with restrained fantasy accents (about 70/30).
- Solo and multiplayer.
- Android, PC, and console controls; mobile performance is a first-class constraint.
- Server-authoritative progression and purchases. No pay-to-win advantages.

## World zones
1. Whispering Forest
2. Azure Falls
3. Forgotten Ridge
4. Frozen Reverie
5. Heaven's Edge
6. Celestial Summit

## First vertical slice
Base Camp → Forest Trail → Fallen Timber → River Crossing → Cliffside Path → Forest Camp checkpoint.

## Repository map
- `docs/`: design, level layout, obstacles, optimization, Studio workflow, monetization and rankings.
- `src/server/`: server-side Luau starter modules for profiles, checkpoints, summit awards, rankings, regions, passes, and donation receipts.
- `src/client/`: client implementation notes.
- `studio/`: Roblox Studio assembly notes.
- `assets/`: asset sourcing and licensing notes.

## Development workflow
1. Read [GAME-DESIGN.md](GAME-DESIGN.md) and [ROADMAP.md](ROADMAP.md).
2. Follow [Roblox Studio setup](docs/roblox-studio-setup.md).
3. Build the vertical slice before monetization systems.
4. Test touch controls and server validation in Studio before publishing.

## Important
Never trust the client for summit counts, leaderboard writes, game-pass ownership, donation amounts, or region IDs. Do not collect GPS coordinates or street addresses for regional rankings. Players choose a broad public region voluntarily.
