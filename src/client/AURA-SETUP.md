# Aura client setup

Install `AuraWardrobe.client.lua` as a LocalScript in StarterPlayer > StarterPlayerScripts.

The script creates a responsive, touch-friendly MYTHIC WARDROBE panel and a persistent on-screen open button. Press K on PC to toggle it. The UI asks the server for the catalog and sends equip/unequip requests; it never decides ownership.

Before testing paid purchase prompts, update the pass IDs in the script's `PASS_IDS` table to match `src/server/Config.lua`. The server remains authoritative and will reject equip requests without verified ownership.

The 3D Aura Sanctuary and live viewport preview are map/Studio tasks and are not created by this script.
