# MYTHIC SUMMIT — Creator Control Center

Status: design and server-side security foundation prepared; Roblox Studio validation pending.

## Ownership model

MYTHIC SUMMIT uses a single-owner administration model. There are no staff, moderator, admin, or super-admin roles in the initial release.

- The only privileged identity is THE CREATOR.
- Authorization is based on the Creator's numeric Roblox UserId, checked on the server.
- Usernames, display names, client attributes, client role values, and hidden UI buttons are never proof of ownership.
- An unset owner ID (zero) fails closed and grants access to nobody.
- Creator tools must not be exposed until the real Roblox UserId is configured and verified.

## Control Center modules

1. Overview — player/server status and operational health.
2. Player Management — inspect player profile, progression, inventory, and relevant history.
3. Aura & Rewards — grant eligible Free, Premium, or Mythic cosmetics; grant titles and approved achievements; preview and confirm gifts.
4. Player Moderation — investigate reports and apply documented actions with a reason.
5. World & Server Control — announcements, maintenance state, emergency feature switches, and safe server operations.
6. Event Management — configure and monitor community events and rewards.
7. Analytics — visits, active players, summit completions, playtime, checkpoint friction, and cosmetic usage where available.
8. Bug & Support — review player-submitted issues and verified recovery requests.
9. Security Center — owner access checks, rate limits, emergency lock, and operational safeguards.
10. Audit Logs — durable history of privileged actions.
11. System Settings — carefully scoped configuration controls.

## Creator-only reward policy

- Creator's Blessing is a direct, non-random gift.
- Gifts are permanent inventory entitlements and must be idempotent.
- Every grant records actor UserId, target UserId, reward identifier, timestamp, and reason.
- Mythic Aura access is owner-only unless a later explicit design decision changes this.
- Never grant gameplay power, checkpoint skips, movement advantages, or exclusive route access as compensation.
- No paid random crates or randomized reward purchases.

## Security requirements

- Every privileged request is authorized on the server for the current Player instance.
- Never rely on LocalScript checks or UI visibility.
- Validate reward IDs, target UserIds, action parameters, and rate limits on the server.
- Audit important actions; if an action requires an audit record and the record cannot be persisted, fail the action closed.
- Require confirmation for destructive operations.
- Keep emergency controls narrowly scoped and reversible where possible.
- Do not expose raw DataStore errors or internal security details to ordinary players.

## Implementation sequence

1. Owner identity configuration, server-side access gate, and audit foundation.
2. Secure RemoteEvent/RemoteFunction boundary and Control Center UI.
3. Player inspection and moderation workflows.
4. Aura inventory, Creator's Blessing, and reward audit integration.
5. Announcements, events, world/server operations.
6. Analytics, support, security settings, and Studio test matrix.

## Current implementation

- `CreatorConfig.lua`: owner UserId placeholder (zero; access disabled by default).
- `CreatorAccessService.lua`: server-side numeric UserId authorization.
- `CreatorAuditService.lua`: bounded persistent audit history with owner-only read/write access.
- No client-facing admin remotes or UI are enabled yet.
- No Roblox UserId has been supplied or configured.
- DataStore behavior, Luau runtime behavior, and exploit-resistance require private Roblox Studio testing.
