# Summit Story Cinematics

## Files
- `src/server/SummitStoryService.lua`: server-authoritative solo trigger and consent-based duo invitation.
- `src/client/SummitStory.client.lua`: local camera, captions, lighting, skip, and duo invitation UI.

## Studio installation
1. Create ModuleScript `SummitStoryService` under ServerScriptService and paste the server file.
2. Create LocalScript `SummitStory.client.lua` under StarterPlayer > StarterPlayerScripts and paste the client file.
3. Ensure `SummitFinish` tag is applied to the summit finish BasePart.
4. Set Attribute `IsSummitFinish` (Boolean) to true on that same BasePart so the client can show the duo invite button.
5. Add `require(script.Parent.SummitStoryService).Init()` to Bootstrap.server.lua before SummitService.Init().
6. In SummitService.handleTouch, after a successful PlayerDataService.AddSummit and leaderboard updates, call `SummitStoryService.OnSummitReached(player)`.
7. Test with Start Server and at least two clients. Both players must be within 35 studs of a tagged SummitFinish part; the invited player must accept before the duo story starts.

## Notes and limitations
- The solo story starts after the server confirms a summit award.
- Duo story is opt-in; no relationship status is requested or inferred. Either player can invite a nearby player.
- This is a first cinematic prototype. Camera framing is relative to the local avatar; final shots should be tuned after the summit geometry exists.
- The current prototype does not yet include voice acting, custom animations, a dedicated music asset, or the final Eternal Echo environment. Add only audio assets permitted for this experience.
- Test camera restoration, respawn/disconnect behavior, mobile touch UI, and multiplayer timing in Studio before public release.
- Do not treat client visuals as proof of summit completion; all awards remain server-controlled.
