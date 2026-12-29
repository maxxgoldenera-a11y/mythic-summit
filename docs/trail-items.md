# Trail Items — Progress Assistance Without Skipping the Mountain

## Design goals

Trail Items are optional tools that make long expeditions more comfortable. They must support player progression without turning the mountain into a pay-to-win course or making the designed obstacles irrelevant.

- Every required main-route obstacle must remain completable with default movement.
- No item may teleport a player past checkpoints, grant checkpoint credit, or directly award a summit.
- The server owns item eligibility and movement changes; client-side tool edits are never trusted.
- Items must be readable and comfortable on touch, keyboard, and controller.
- Keep the initial item roster small until the core mountain is playtested.

## First approved item: Windrunner Boots

**Role:** wearable movement assistance for open paths and long connective sections. The item appears in the inventory as boots, but no shoe model is attached to the avatar.

**Initial tuning proposal (not engine-tested):**
- Initial tuning proposal: approximately +10% above the character's normal WalkSpeed; this is not engine-tested and may be reduced after playtesting.
- Do not increase JumpPower or JumpHeight.
- Do not render a shoe mesh or accessory on the avatar. Show only a restrained wind effect around the feet: minimal while idle and more visible during movement.
- Restore the character's normal WalkSpeed immediately when unequipped, on death, on respawn, and when the player leaves.
- The server validates the equipped state and clamps the resulting WalkSpeed to the configured limit.
- Never trust a client-reported speed or client-created Tool.
- Do not let Windrunner Boots alter checkpoint order, grant progress, or bypass server-side summit validation.

The 10% value is a starting point for playtesting, not a final balance value. If it makes precision sections less controllable, reduce it or make it unavailable while the player is inside explicitly marked precision challenge volumes. Do not silently change movement in the middle of a jump. Wind particles must remain lightweight, avoid covering the feet/landing surfaces, and respect the player's local visual-quality setting.

## Access and fairness

Recommended initial policy:
- Make Windrunner Boots earnable through ordinary progression or a Base Camp tutorial reward.
- Do not make it mandatory and do not lock the only viable route behind it.
- Keep any future paid cosmetics separate from movement assistance.
- Do not add paid consumable boosts or random item crates.

The exact unlock checkpoint should be selected after the first route playtest. A sensible candidate is after the player has learned basic jumping and moving platforms, rather than at spawn.

## Competitive integrity

- Assisted runs should be recorded separately from unassisted best-time records if Windrunner Boots materially change movement.
- The item must never grant summit eligibility or bypass the existing server-awarded completion flow.
- If a future leaderboard supports assisted runs, label the category clearly rather than mixing the times.

## Future item candidates — design only

Do not implement these until Windrunner Boots have passed touch and controller playtests:
- **Climber's Grip:** a short, limited recovery assist for designated climb surfaces; cannot attach to arbitrary geometry.
- **Trail Lantern:** improves visibility in dark sections without revealing hidden routes or changing collision.
- **Restoration Charm:** a one-time return to the most recently activated checkpoint; cannot be used to skip forward.

## Validation before implementation

- [ ] Test normal movement and Windrunner Boots movement on touch, keyboard, and controller.
- [ ] Confirm the movement modifier does not make jumps overshoot or create unintended skips.
- [ ] Confirm unequip, death, respawn, and disconnect always restore normal movement.
- [ ] Confirm server-side speed limits cannot be bypassed by client manipulation.
- [ ] Confirm checkpoint order and summit validation are unchanged.
- [ ] Compare assisted and unassisted completion times.
- [ ] Profile replication and tool behavior on low-end Android.

## Current status

This document is a design specification only. Windrunner Boots have been approved as a concept, but no item inventory, purchase, or movement modifier has been implemented yet. Roblox Studio testing is required before enabling the item in a live experience.
