# Prototype v1.4 — air mobility, vertical combat, AI squad and pass-and-play

## Controls and combat
- Increased air steering responsiveness for mid-air dodging.
- Added a second jump while airborne.
- Mouse aiming can target upper/lower lanes; W/Up + J aims upward and S/Down + J aims downward for keyboard-only play.
- Muzzle flash follows the shot direction.

## Vertical level structure
- Existing long on-foot stages now contain raised platforms and lower tunnel access through surface gaps.
- Enemies and allied AI can target opponents separated vertically by those lanes.

## Squad and player configuration
- Three AI squad companions spawn with the active hero, follow across lanes with jump support, shoot/reload/melee and provide mounted fire support.
- Main menu supports 1–4 human seats, unique character assignment per seat, and arbitrary Earth/Space distribution.
- Stage progression alternates Earth 1 → Space 1 → Earth 2 → Space 2 ... until the shared finale.
- Multiplayer pass-and-play hand-offs pause action in a small overlay without hiding the game world.

## Limitations
- Pass-and-play is one human-controlled hero at a time; the other three members of the active crew are AI. Simultaneous local and online multiplayer are not implemented.
- Upper/lower geometry is procedural prototype scaffolding, not final hand-authored level art.
- Godot was not installed in this environment, so runtime playtesting remains required.

## Vertical lane collision update
- Raised ledges and lower-tunnel platforms use a dedicated collision layer and one-way collision for character bodies.
- Projectiles ignore those ledges but still collide with the main terrain and enemies, allowing clear shots between vertically separated combat lanes.
- Invisible lane-entry markers allow AI companions to route toward a main-floor opening when the player enters the lower tunnel.
