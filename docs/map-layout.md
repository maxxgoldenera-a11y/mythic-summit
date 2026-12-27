# Map Layout — 18 Checkpoint Route

## Route and target pacing
Base Camp (spawn; not counted) → six zones → Celestial Summit.
Target first clear: approximately 45–60 minutes, subject to playtesting.

## Checkpoint allocation
| Zone | IDs | Milestone names | Design intent |
|---|---:|---|---|
| Whispering Forest | 1–3 | Forest Trail; Fallen Timber; Forest Camp | Teach movement, logs, river stones, first precision sequence |
| Azure Falls | 4–6 | River Stones; Hanging Bridge; Upper Falls | Moving platforms, exposed bridge, waterfall traversal |
| Forgotten Ridge | 7–9 | Ruined Gate; Pillar Run; Broken Archive | Pillar jumps, collapsing platforms, multi-stage ruins |
| Frozen Reverie | 10–12 | Ice Cavern; Frozen Steps; Glacier Rest | Controlled slippery movement and readable timed platforms |
| Heaven's Edge | 13–16 | Windward Ledge; Sky Bridges; Needle Ascent; Last Refuge | Hardest precision zone, narrow ledges, moving platforms, wall jumps |
| Celestial Summit | 17–18 | Cloud Gate; Eternal Echo | Final ascent, reveal approach, summit finish |

Checkpoint labels are defined in `src/server/CheckpointService.lua`. Create one BasePart per ID, tag it `Checkpoint`, and set integer Attribute `CheckpointId` to its unique value. Do not duplicate IDs.

## Route pacing
- Place meaningful obstacle sections between checkpoints.
- Checkpoints 3, 6, 9, 12, and 16 are zone milestones with safe resting views.
- Heaven's Edge is hardest, but its spacing must avoid excessive replay.
- Checkpoint 18 is the pre-finish milestone; the separate finish trigger is tagged `SummitFinish`.
- Base Camp is the default spawn until checkpoint 1 is earned.

## Set dressing and social spaces
- Keep kiosks and leaderboards at Base Camp, outside the climbing line.
- Add scenic viewpoints near milestones without blocking the route.
- Place Summit Memory Billboard beside, not on top of, the finish and cinematic staging area.
- Leave staging space for one avatar (Solo) or two avatars (Duo).

## Build constraints
- Visible approach, landing zone, and recovery path for every obstacle.
- Camera clearance around narrow ledges.
- Readable silhouettes, consistent collision, stable platform timing.
- Reuse scenery and profile on low-end Android.
