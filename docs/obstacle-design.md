# Obstacle Design

## Supported obstacle families
- Precision jumps
- Moving platforms
- Disappearing/falling platforms
- Wall jumps
- Narrow ledges
- Multi-stage sequences

## Fairness checklist
- [ ] Landing surface is visible before commitment.
- [ ] Collision geometry matches visible geometry.
- [ ] Timing pattern can be learned and repeated.
- [ ] Camera does not clip or hide the next target.
- [ ] Touch controls can reach the required movement.
- [ ] Failure has a reasonable recovery path.
- [ ] No invisible or random unavoidable hazard.

## Extreme difficulty
Increase precision, sequencing, and timing demands gradually. Do not make difficulty depend on latency-sensitive single-frame windows, hidden hitboxes, or inconsistent physics.
