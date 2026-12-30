# Pathfinding and mountain traversal audit

## Current validation policy — platformer traversal

MYTHIC SUMMIT is a platformer. PathfindingService is an optional NPC-navigation diagnostic and is not a player-route acceptance gate. Record every NoPath result and its count as **ACCEPTED / PASS — NOT APPLICABLE** for map acceptance. Preserve the raw Success/NoPath results and configuration in diagnostic records. Do not modify terrain, platforms, obstacles, checkpoints, or production settings solely to eliminate NoPath.

Map validation prioritizes collision and CanCollide, route geometry, reachability using player movement, moving-platform behavior, checkpoints and respawn, a continuous Base Camp-to-Celestial Summit climb, and Summit Award with no duplicate award. Use the live position of moving platforms such as FairLanding_3 for any supplemental steering diagnostic. An automated steering failure alone does not establish a map defect. Change map or gameplay only after a real defect is demonstrated and changes are authorized.

Human-controlled continuous traversal remains **NOT TESTED** until a human completes it. Automated steering is supplemental evidence only. Earlier reports below retain their original observations and labels as historical records; this policy supersedes any earlier interpretation of NoPath as a map failure.

Local Studio validation, 2026-12-30. Baseline `f48d453f91d9ae3f2061ff542b4fd526c30f691b`. The saved `Place1.rbxl` remained the runtime reference. The generator was not run and world geometry was not changed.

## Pathfinding

Run `studio/AuditPathfinding.lua` on the server during a local Play session. It prints and returns a JSON-compatible report with start/destination coordinates, status, waypoint counts, jump counts and endpoint coordinates for successful paths. Each segment runs from the preceding checkpoint (or base spawn) to the next checkpoint. The audit performs no character movement or world edits.

The final audit run returned 12/18 successes with defaults, 9/18 with explicit radius 2 / height 5 / jumping enabled, 11/18 with radius 1 / height 4 / jumping enabled, and 0/18 with jumping disabled. The previous report recorded 9 NoPath results without segment IDs. Repeated runs produced different results. Dynamic geometry and navigation data may contribute to the variation. These are observations from one run, not a guarantee of stable navigation.

| Segment | Default | Radius 2, height 5, jump | Radius 1, height 4, jump | Approx. max gap | Approx. max rise |
| --- | --- | --- | --- | ---: | ---: |
| 1 | Success | Success | Success | 6 | 2.1 |
| 2 | NoPath | NoPath | NoPath | 4.4 | 3.92 |
| 3 | NoPath | NoPath | NoPath | 6.66 | 4.93 |
| 4 | Success | Success | Success | 2.9 | 4.93 |
| 5 | NoPath | NoPath | NoPath | 3.87 | 3.92 |
| 6 | NoPath | NoPath | NoPath | 6.6 | 3.92 |
| 7 | NoPath | NoPath | NoPath | 6.77 | 3.92 |
| 8 | Success | Success | Success | 4.4 | 3.92 |
| 9 | Success | Success | Success | 3.23 | 4.93 |
| 10 | Success | NoPath | NoPath | 6.28 | 4.93 |
| 11 | Success | NoPath | Success | 4.34 | 3.92 |
| 12 | Success | NoPath | Success | 4.44 | 3.92 |
| 13 | Success | Success | Success | 4.65 | 4.93 |
| 14 | Success | Success | Success | 5.96 | 4.93 |
| 15 | Success | Success | Success | 3.39 | 3.92 |
| 16 | Success | Success | Success | 6.38 | 3.92 |
| 17 | NoPath | NoPath | NoPath | 6.89 | 3.92 |
| 18 | Success | Success | Success | 4.88 | 5 |

Distances are in studs. Gap and rise are geometric estimates along the center-to-center lines of the selected sequence of axis-aligned landing surfaces, including connection steps. They do not account for dynamic obstacle motion, character width, or all possible routes. The no-jump configuration returned NoPath for all 18 segments. Successful paths included jump waypoints in aggregate. The Studio navigation mesh overlay was visually inspected at all 18 segments in Edit mode during the follow-up. The overlay showed surfaces over the platforms and separated edges near jumps. The visual review cannot establish a single cause for each NoPath result.

All 85 connection steps and all 90 FairLanding parts had CanCollide and CanQuery enabled. Original obstacles remain in place. Water pools and decorative crystals/ribbons were non-collidable, while waterfall veils, logs, pillars, pendulums and the orbiting bridge were collidable in the inspected snapshot. Moving parts can change the available route. NPC path generation and a player's timed jumps are different tests.

## Continuous local traversal

**PASS, automated steering with normal character physics.** Starting at Base Camp, the test held normal W input, oriented the camera toward successive existing landings and used normal Humanoid jumping states near edges. The successful run made no teleport or reset calls between segments. The server-replicated checkpoint attribute was observed in order 1 through 18. Summit count subsequently reached 1 and the expedition reset to checkpoint 0 as implemented. The input controller provided steering and jump timing, so an entirely human-controlled unaided run remains NOT TESTED.

Separate diagnostic attempts failed at segment 4 while steering between landings. A subsequent segment-only run from checkpoint 3 succeeded. A separate local respawn test killed the character after checkpoint 3 and observed checkpoint 3 restored at the pad (root approximately 3.2 studs from its center). These diagnostic respawns are excluded from the successful continuous run. No segment was proven physically impassable and no map changes were made.

## Regression

- PASS — 66 baseline Luau files compiled in Studio without execution. The new read-only audit script also compiled and ran.
- PASS — 3 existing offline manifest tests.
- PASS — Bootstrap's 36 direct module references and CheckpointService's 3 direct references resolved in the repository. Local startup and checkpoint activation were observed.
- BLOCKED — Cloud persistence and MemoryStore in the unpublished local place. The expected MemoryStore warning and unconfigured Rewarded Ad Aura notice appeared.
- NOT TESTED — Human-only traversal, multiplayer and staging persistence. Security-focused assessment was not performed.

## Final visual follow-up

- PASS — Enabled Studio's Navigation mesh visualization and inspected a view centered on each of the 18 segments. Restored the visualization toggle afterward. Platform edges and changes in elevation are visible in the overlay. The screenshots are snapshots of the Edit world and do not capture every state of moving obstacles.
- NoPath remains a pathfinding result. The earlier successful continuously steered run is evidence of physical traversal under that test method. It does not establish human-only completion or prove the cause of each NoPath.
- NOT TESTED — A human-controlled continuous climb was not performed in this follow-up. No automated input was substituted.

## Final regression follow-up

The following local Play run used the existing read-only audit script. No world or obstacle changes were made. Results vary between runs.

| Segment | Default | Radius 2 / height 5 / jump | Radius 1 / height 4 / jump | NoPath classification |
| --- | --- | --- | --- | --- |
| 1 | Success | Success | Success | No NoPath observed |
| 2 | NoPath | NoPath | NoPath | Undetermined |
| 3 | NoPath | NoPath | NoPath | Undetermined |
| 4 | Success | Success | Success | No NoPath observed |
| 5 | NoPath | NoPath | NoPath | Undetermined |
| 6 | NoPath | NoPath | NoPath | Undetermined |
| 7 | NoPath | NoPath | NoPath | Undetermined |
| 8 | Success | Success | Success | No NoPath observed |
| 9 | Success | Success | Success | No NoPath observed |
| 10 | NoPath | Success | NoPath | Undetermined |
| 11 | NoPath | Success | Success | Undetermined |
| 12 | NoPath | Success | Success | Undetermined |
| 13 | Success | Success | Success | No NoPath observed |
| 14 | Success | Success | Success | No NoPath observed |
| 15 | Success | Success | Success | No NoPath observed |
| 16 | Success | NoPath | Success | Undetermined |
| 17 | NoPath | NoPath | NoPath | Undetermined |
| 18 | Success | Success | Success | No NoPath observed |

Default returned NoPath on 9/18 segments. The explicit radius-2 configuration returned NoPath on 7/18 and the small agent on 7/18. With jumping disabled, 17/18 returned NoPath. A pathfinding limitation is plausible for jump-dependent gaps, but these measurements do not establish the cause of each result. No physical geometry defect was confirmed.

Three additional automated-steering traversal attempts stopped at segments 7, 5 and 4 respectively. These are controller failures during the present runs. The earlier continuous successful run remains recorded above. No human-only traversal or Summit award was revalidated in this follow-up.

## Gameplay regression follow-up

A fresh local Play run completed all 18 checkpoints in order with automated camera steering, normal W input and Humanoid jumps. The server reported one Summit and reset the expedition to checkpoint 0. This is an assisted traversal test, and human-only completion remains untested.

The read-only pathfinding audit returned default Success on 8/18 segments. NoPath occurred on segments 2, 3, 5, 6, 7, 10, 11, 12, 16 and 17. Explicit radius 2 / height 5 / jump succeeded on 9/18, and radius 1 / height 4 / jump succeeded on 12/18. NoJump succeeded on 0/18. No new physical geometry defect was established; individual NoPath causes remain undetermined. Results can vary with the running scene and navigation data.

## Latest local diagnostic interpretation

The subsequent local diagnostic returned default Success on 11/18 and NoPath on 7/18 (segments 2, 3, 5, 6, 7, 16, 17). The seven NoPath results are **ACCEPTED / PASS — NOT APPLICABLE** for map acceptance. Segment 16 returned Success with standardJump and offsetLeft. No physical defect was established by these results.

FairLanding_3 in segment 6 was observed moving at runtime. It has the MovingObstacle tag, a 14-stud Z travel offset and a 5-second travel time. The static-target steering diagnostic failed near this platform; its target did not track the platform's actual position. This does not establish that a human cannot reach it. Manual climb remains NOT TESTED. The local controlled Summit Award and duplicate-award checks passed; these do not establish human traversal or cloud persistence.
