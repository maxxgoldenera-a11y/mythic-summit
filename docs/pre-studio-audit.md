# Pre-Studio Source Audit

Date: 2026-12-28
Scope: Aura system, Memory Fragment reward progression, and player profile persistence.
Target branch: feat/aura-pre-studio-hardening

## Changes applied in this audit

- Aura profile writes are serialized per player within one server. A waiting save takes its snapshot only after the previous write completes, preventing an older local autosave snapshot from overwriting a newer equip/unequip operation.
- Aura DataStore reads and writes retry transient failures up to three times. A failed read does not create an empty profile.
- Local Aura quality recalculates when AdaptiveState or EnvironmentZone changes. Zone intensity remains part of the local rate calculation.
- Local quality is applied to newly replicated Aura ParticleEmitters and PointLights.
- Main player profile reads retry transient failures up to three times and publish ProfileDataUnavailable when the profile cannot be loaded.
- Main player profile saves wait for an in-flight save instead of silently skipping leave/shutdown persistence.
- The secret epilogue reward is server-authoritative and requires six persisted Memory Fragments plus a separate epilogue trigger. The generic summit cinematic is not a reward trigger.

## Known release blockers / not yet implemented

1. **Cross-server session locking:** PlayerProfiles, AuraProfiles, and MemoryFragments currently do not have a shared lease/session-lock protocol. Per-server save serialization is not cross-server protection. Before a public launch, add a robust lease with expiration, renewal, conflict handling, and safe release, or otherwise prevent concurrent sessions for the same user.
2. **Checkpoint persistence:** CheckpointService is intentionally session-only in this branch. Verify the separate checkpoint persistence PR before treating checkpoints as persistent.
3. **Studio validation:** No Roblox Studio runtime tests have been performed. DataStore APIs, prompt interactions, Beam/ParticleEmitter visuals, respawn, replication, and Android performance remain unverified.
4. **Game Pass configuration:** All pass IDs are still zero placeholders. Purchase prompts must remain unavailable until real Creator Dashboard IDs are configured and tested.
5. **World authoring:** Seven AuraZone volumes, six Memory Fragment objects, and the separate Lonely Soul epilogue completion prompt must be placed and tagged in Studio with the documented exact names and attributes.
6. **Cross-server reward recovery:** The epilogue service retries a failed Aura grant during the session and repairs on a later join. This is not a substitute for session locking or a durable reward outbox. Test the case where a player leaves during a transient DataStore outage.

## Manual Studio test matrix

- Fresh player: profile loads, default free Auras unlock, and no paid Aura is marked owned.
- Returning player: summits, Aura ownership, equipped Aura, and Memory Fragments restore.
- DataStore failure simulation: profile remains unavailable rather than being overwritten as empty.
- Equip/unequip rapidly while autosave runs: final equipped Aura remains the latest confirmed selection.
- Respawn while Aura is equipped: effects are restored exactly once and old attachments are removed.
- Zone transition while Idle, Moving, Jumping, and Landing: server intensity and local quality mode stay consistent.
- Two clients: Full Visibility is replicated, while each viewer's quality setting changes only their own visual rendering.
- Purchase: configured pass ownership is revalidated server-side after a successful prompt; client input alone cannot grant an Aura.
- Story: fragments persist, duplicate collection is idempotent, epilogue trigger rejects players missing any fragment, and only the epilogue awards Beyond the Summit.
- Mobile: Performance mode reduces particles and lights without changing Aura ownership, equip state, or gameplay.

## Validation status

Source-level review only. No Luau analyzer, Roblox Studio test, live DataStore test, purchase test, or Android multiplayer performance test has been run. Do not merge this stack as release-ready until the blockers and manual test matrix are addressed.
