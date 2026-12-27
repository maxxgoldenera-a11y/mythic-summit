# Summit Story Cinematics

## Experience
- Solo: **The Last Light** — reflective adventure and self-discovery.
- Duo: **Two Souls, One Horizon** — warm romantic-dreamy atmosphere for two consenting players; friends or partners can use it.
- Shared lore: **Eternal Echo**.
- After the server confirms a summit award, the player chooses Solo or invites a nearby player for Duo. Duo requires explicit acceptance.

## Files and installation
1. Place `SummitStoryService.lua` as ModuleScript under ServerScriptService.
2. Place `SummitStory.client.lua` as LocalScript under StarterPlayer > StarterPlayerScripts.
3. Tag the summit finish BasePart with CollectionService tag `SummitFinish`.
4. Bootstrap initializes SummitStoryService before SummitService.
5. SummitService calls OnSummitReached only after the server-side summit award succeeds.
6. Both players must remain within the summit radius for Duo acceptance.

## Current prototype scope
- Server validates summit proximity, solo start, invitation target, expiry, and Duo consent.
- Client presents story choice, invitation UI, local camera shots, captions, skip, and restrained color/bloom.
- Camera shots are placeholder compositions relative to the local avatar; they do not yet frame both avatars together.
- No voice acting, final music, custom avatar animation, Eternal Echo environment prop, or final choreography yet.

## Studio acceptance tests
- Solo reaches summit, chooses Solo, skips, and regains normal camera.
- Duo invite can be declined or expire without starting.
- Both players must be at summit and accept before both receive Duo.
- If either leaves or moves away before acceptance, Duo does not start.
- Test touch UI, camera restoration, respawn, and simultaneous requests with two clients.
