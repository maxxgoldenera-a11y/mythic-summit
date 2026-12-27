# Obstacle Design — Extreme but Fair

## Supported obstacle families
- Precision jumps with visible landing targets.
- Moving platforms with learnable cycles and visual cues.
- Falling/disappearing platforms with clear warning states.
- Wall-jump sequences with consistent detection.
- Narrow ledges with camera clearance and forgiving collision margins.
- Multi-stage sequences with safe recovery points.

## Difficulty curve
1. Whispering Forest: teach and combine basic jumps; low punishment.
2. Azure Falls: introduce timing and moving platforms.
3. Forgotten Ridge: combine precision and collapsing surfaces.
4. Frozen Reverie: controlled traction changes and timed routes; no unpredictable sliding.
5. Heaven's Edge: highest precision and multi-stage sequences, broken into checkpointed sections.
6. Celestial Summit: short, dramatic final ascent; climactic, not exhausting.

## Fairness checklist
- [ ] Landing surfaces visible before commitment.
- [ ] Collision geometry matches visible geometry.
- [ ] Timing patterns learnable and repeatable.
- [ ] No latency-sensitive single-frame windows.
- [ ] Camera does not hide the next target.
- [ ] Touch controls can reach every required movement.
- [ ] Failure does not force replay of several cleared sections.
- [ ] No invisible or random unavoidable hazard.
- [ ] Checkpoints are sequential and cannot be skipped by touching a later one.
- [ ] Every zone milestone has a safe rest/viewpoint.

## Playtest targets
Measure actual first-clear time, deaths per obstacle, checkpoint retries, and completion rate on touch and keyboard/controller. Adjust from observed results; 45–60 minutes is a target, not a guarantee.
