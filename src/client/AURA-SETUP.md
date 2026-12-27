# Aura client setup

Install `AuraWardrobe.client.lua` as a LocalScript in StarterPlayer > StarterPlayerScripts.

The script creates a responsive, touch-friendly MYTHIC WARDROBE panel and an on-screen open button. Press K on PC to toggle it; mobile players use the button. Each Aura has a private four-second particle preview. Preview does not equip the Aura or reveal an unowned Aura to other players.

The panel includes a local Full / Balanced / Performance quality selector. It scales particle and light rendering only on the local client; the server remains authoritative and other players continue to see the complete Aura identity. The selection is session-only.

Purchase prompts use the pass IDs sent by the server catalog. Configure the pass IDs in `src/server/Config.lua`; do not duplicate IDs in the client script.

The 3D Aura Sanctuary is still a map/Studio task. The wardrobe preview is implemented, but the physical showcase platform and environmental staging are not.
