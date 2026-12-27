# Obstacle Design — Strange, Learnable, and Fair

## Design promise

MYTHIC SUMMIT should feel like a surreal mountain expedition, not a sequence of generic kill-bricks. Obstacles may look unusual, dreamlike, or physically impossible at first glance, but every required route must be understandable and consistently traversable.

Difficulty comes from reading the environment, choosing a line, controlling momentum, and learning a repeatable pattern. It must not come from hidden hitboxes, random unavoidable hazards, or frame-perfect inputs.

## Core obstacle language

- **Unusual silhouette, honest collision:** the art can be strange, but the walkable/collidable shape must match what players see.
- **Readable before commitment:** show the landing target, movement direction, timing cue, or safe route before the player has to act.
- **One new idea at a time:** introduce a mechanic safely, then combine it with previously learned mechanics.
- **Recoverable challenge:** a miss should usually return the player to a nearby safe surface or checkpoint, not erase a long section.
- **Touch-first feasibility:** every required jump, turn, and interaction must be comfortable on a phone screen.
- **No mandatory paid assistance:** every main-route obstacle must be completable with default movement and no paid item.

## Zone-by-zone obstacle identity

### 1. Whispering Forest — learn to trust the path
- **Whispering Roots:** thick roots form a crooked staircase; the odd angles teach players to read landing surfaces.
- **Sleeping Log:** a broad fallen trunk slowly rolls between two stable positions. Its motion is slow and repeatable.
- **Mosslight Stones:** stepping stones illuminate in a fixed sequence; players can pause on a nearby bank to observe the pattern.
- **Canopy Gap:** a short series of broad branch platforms introduces precision jumping with generous margins.

### 2. Azure Falls — move with the water
- **Tumbling Basalt:** large stones rise and lower in a repeating cycle beside the waterfall.
- **Veil Passage:** a route passes behind a curtain of water; the safe ledge is outlined by natural light and readable from the approach.
- **Suspended Spray Bridge:** broad bridge sections sway gently, with a stable rhythm rather than random physics.
- **Current Steps:** water-driven platforms move in a fixed loop; players can wait for the next cycle from a safe landing.

### 3. Forgotten Ridge — navigate a broken memory
- **Tilted Archive:** leaning stone slabs create a zig-zag climb with visible, wide landing shelves.
- **Memory Collapse:** cracked platforms show a clear warning animation before disappearing, then return on a predictable timer.
- **Floating Ruin:** separated ruin fragments form a strange-looking but geometrically honest path.
- **Echo Pillars:** pillars activate in a repeating order; the sequence is learnable and does not require a single-frame reaction.

### 4. Frozen Reverie — control momentum
- **Glass-Ice Traverse:** a wide icy lane introduces controlled sliding with a safe runout.
- **Frosted Pendulums:** slow swinging ice formations create timed openings with clear visual cues.
- **Crystal Stair:** crystals rise in a fixed pattern, leaving enough time to step between them.
- **Blue Mirror:** a reflective surface obscures depth slightly, but edge markers preserve landing readability.

### 5. Heaven's Edge — the mastery test
- **Cloudfold Steps:** cloud-like platforms appear solid through a visible shimmer before becoming walkable.
- **Windward Ribbons:** broad suspended paths curve around the cliff; wind changes are signaled before affecting movement.
- **Needle Ascent:** narrow-looking spires have generous invisible-free collision margins and clear camera framing.
- **Three-Horizon Sequence:** a multi-stage precision route with a safe shelf between each stage. This is the hardest zone, not a test of latency.

### 6. Celestial Summit — a short, memorable finale
- **Orbiting Fragments:** large stone fragments move in a slow, repeating orbit to create a final route.
- **The Last Crossing:** a short sequence combines familiar mechanics from earlier zones, without introducing a surprise rule.
- **Eternal Echo Approach:** the final path opens into a calm cinematic space; avoid adding exhausting obstacles after the climax.

## Difficulty and pacing

- **Checkpoints 1–3:** teach movement and observation; forgiving failure.
- **Checkpoints 4–6:** introduce timing and moving surfaces.
- **Checkpoints 7–9:** combine known mechanics and readable collapse warnings.
- **Checkpoints 10–12:** teach controlled momentum and traction.
- **Checkpoints 13–16:** highest precision and multi-stage combinations, split by safe shelves.
- **Checkpoints 17–18:** short final ascent and cinematic arrival.

A checkpoint milestone should feel like a meaningful rest, viewpoint, and progress confirmation. Keep the target first-clear duration at 45–60 minutes as a playtest hypothesis, not a guaranteed time.

## Obstacle acceptance checklist

- [ ] A first-time player can identify the next safe landing from the approach.
- [ ] The visible geometry and collision geometry agree.
- [ ] Moving hazards follow repeatable, observable cycles.
- [ ] No required action depends on a single-frame timing window.
- [ ] Camera framing does not hide the landing or next obstacle.
- [ ] Touch controls can perform the required movement without awkward simultaneous inputs.
- [ ] No random or invisible unavoidable hazard.
- [ ] Failure does not force replay of multiple already-cleared sections.
- [ ] Every new mechanic is introduced in a low-risk context before being combined.
- [ ] Every main route is completable without a Game Pass or assist item.
- [ ] Effects, moving parts, and collision checks are profiled on low-end Android.

## Playtest metrics

Record completion time, deaths per obstacle, retries per checkpoint, first-try success, route abandonment, and control comfort on touch, keyboard, and controller. Use the results to tune geometry and timing. Do not increase difficulty solely by shrinking platforms or shortening timers.
