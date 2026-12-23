# Prototype v1.3 — Combat Feel Pass

## Why this revision exists

The previous build was a useful placeholder but combat felt stiff, the route was too short, enemy pressure was too simple, and shots were difficult to see. This pass addresses those specific problems without claiming that the game is near final quality.

## Changes

- Expanded each connected stage to 12,800 world units (ten 1280px screens), with combat through the first 10,000 units and a longer refuge section.
- Spread the base enemy line through the long combat route and added seven timed squad encounters per stage. Squads alternate between two and three enemies; the gate opens only after the squad is defeated.
- Made mounted road/flight progression pause at active squad gates rather than bypassing them due to manual movement.
- Kept regular enemy HP in a narrow range and increased difficulty primarily by increasing dodge probability and using more mobile enemy roles later in the campaign.
- Corrected dodge sampling so an enemy rolls once per incoming projectile instead of re-rolling every physics frame while the same shot approaches.
- Player, enemy and boss weapons spawn visible moving projectiles. Visuals include a dark outline, bright colored tracer, white-hot core and brief impact sparks; player muzzle flashes and enemy aim cues remain visible.
- Added a brief melee wind-up and animation-timed impact frame instead of dealing melee damage on the exact input frame.
- Retained player acceleration/deceleration, coyote time, jump buffering and camera smoothing.
- Added finite human ammunition caches along the longer route. Human and alien ammunition remain separate.

## Verification and limitations

Static JSON, sprite dimension, scene path and archive checks are run when packaging. No Godot executable is available in this build environment, so import-time GDScript parsing, collision behavior, visual animation and actual combat duration are not claimed as runtime-verified. Import this version into Godot 4.3+ and test the first stage before using it as the base for more content.
