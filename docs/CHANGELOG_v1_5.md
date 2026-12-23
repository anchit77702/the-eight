# Prototype v1.5 — cinematic storytelling and level-design readability

## Reference-inspired visual/story pass
- Rebuilt the prologue city composition to show Port Meridian at night with apartment/warehouse silhouettes, harbour water, crane, emergency display, SOS message and temporal trace.
- Added subtle pixel-art camera drift to opening story scenes.
- Added in-world temporal gate reveal on the final line of hero-recruitment scenes (without duplicating the Veteran's home gate).
- Added restrained stage ambience for city emergency lights, drifting jungle mist, alien-system lights and space particles.
- Improved ledge material readability using a colour-aware top lip and shadowed underside.
- Fixed stage-title fade by modulating CanvasItem children rather than attempting to modulate the CanvasLayer itself.
- Updated the project title and README; added reference-video style notes.

## Preserved design rules
- The official 20 Earth + 20 Space stage order remains canonical.
- The opening and all cutscenes remain 2D pixel art.
- Combat/resource/dialogue pacing remains a 12–15 minute target, not a forced timer.
- The continuous forward-only route, safe pockets, finite resources, distinct human/alien ammunition pools, all-hero gun + melee combat, pass-and-play up to four and alternating crew progression remain unchanged.

## Verification
Static JSON/resource/package checks should be run when packaging. Godot was not available during this pass, so engine parsing and gameplay performance need confirmation in the Godot editor.
