# MYTHIC SUMMIT — Approved Social & Living-World Systems

Status: approved design / offline implementation in progress. This document does not certify Roblox Studio behavior.

## Social interaction

- Keep Roblox's built-in emotes available and add 20 free MYTHIC SUMMIT emotes.
- The 20 custom emotes are grouped into Greeting & Social, Celebration, Adventure, Relaxation, and Group Interaction.
- Group Emote supports at most six players. No Party System is used.
- Direct player interactions: High Five, Handshake, Wave, Fist Bump, and Friendly Greeting.
- Every direct interaction requires an explicit accept/decline response and close proximity.
- Do not add a custom Player Profile. Use Roblox's built-in friend system.
- No private messaging or external-contact feature is part of this design.

## Social Hub and NPCs

- Base Camp includes a campfire, guitar activity, interactive seating, and a photo gathering area.
- Base Camp uses the same world day/night cycle as all six mountain zones.
- Social activities are optional and grant no gameplay advantage.
- Informational NPC roles: Mountain Keeper, Mountain Guide, Equipment Manager, and Camp Caretaker.
- NPCs have no questlines, personal story arcs, or time-based schedules.
- NPC dialog is informational only.

## Living world

- Day/night and dynamic weather apply to Base Camp and all six zones.
- Weather transitions gradually. Zone identities are preserved: forest mist/drizzle, falls rain/water mist, ridge wind, frozen snow/blizzard, Heaven's Edge clouds/wind, Celestial Summit luminous mist.
- Wind affects anchored, non-collidable foliage and atmospheric particles only. It must never alter obstacle physics or make a route unpredictable.
- Wildlife is ambient only: players may observe and photograph it, but cannot feed, capture, or quest with animals.
- Every zone has distinct ambient sound and original background music. Music can react to major obstacles, the summit approach, Lonely Soul scenes, and Mystery discovery.
- Audio controls are separate for Background Music, Ambient Sound, Sound Effects, and Character Voice. Audio quality target options: Low, Medium, High.

## Multiplayer and platform-managed services

- Target server capacity: 20 players; confirm the actual place setting in Creator Dashboard/Studio.
- Use Roblox-native Join Friend and friend/privacy controls.
- Private Servers should be free if the Roblox Creator Dashboard allows the experience owner to set the price to zero; this is not a code-level switch.
- Do not implement a region selector; Roblox matchmaking chooses regions.
- Server Browser is a desired discovery surface but must use supported Roblox server-list/teleport APIs and must not expose private-server access codes.
- Reconnection after a lost connection is primarily platform/client behavior. The game can restore saved progress after the player rejoins; it cannot run server code on a disconnected client.
- Server announcements, scheduled announcements, event announcements, and global live events must be creator-authorized and rate-limited. Global messages use MessagingService with durable event state; no client may publish announcements.
- Seasonal themes: Winter, Summer, Anniversary, Spring, Autumn. Each may decorate Base Camp and award free, equal-status permanent cosmetics. No rarity tiers, Event Journal, or seasonal mini-games.

## Asset and runtime gates

- Custom emote, paired-interaction, guitar, NPC, wildlife, weather-particle, ambience, and music asset IDs require approved uploaded assets. Keep unset IDs disabled; never fabricate asset IDs.
- Private Server pricing, maximum player count, friend join permissions, and server browser availability must be verified in the Creator Dashboard/Studio.
- All effects must have a low-cost mobile mode. Weather and wind must not change obstacle collision or progression.
- Roblox Studio tests remain mandatory for animation replication, touch UI, audio routing, cross-server MessagingService, TeleportService, memory budgets, DataStore persistence, and multi-server behavior.
