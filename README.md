# The Eight — Fracture of Tomorrow

[Tagged release: v1.5-preview](https://github.com/anchit77702/the-eight/releases/tag/v1.5-preview) — Download the tagged Godot source preview. It is not an exported executable.

**Godot 4.x · 2D pixel-art action adventure · v1.5 public prototype**

Eight characters from different eras form two crews. Their alternating Earth and Space campaigns combine platform combat, dialogue-driven transitions, scarce resources and cooperative squad behavior.

## Run

1. Install Godot 4.3 or newer from the official Godot website.
2. Clone or extract this repository, then import `project.godot`.
3. Press F5. The project uses the GL Compatibility renderer.

## Gameplay

- Eight heroes, two 20-stage route definitions, in-world recruitment and dialogue.
- Alternating Earth/Space stages, safe pockets, resource management, and prototype boss encounters.
- Responsive air movement, double-jump and upper/lower platform routes.
- Three AI companions; 1–4 human players can assign characters and hand off control sequentially.

| Input | Action |
|---|---|
| A / D or arrows | Move |
| Shift | Run |
| Space | Jump / double jump |
| Mouse / J | Aim and fire |
| F / R | Melee / reload |
| E | Interact or advance dialogue |
| Shift + Esc | Skip opening |
| F7 | Preview hero appearance |

**Pass-and-play, not simultaneous local co-op.** Online eight-player co-op is future work. The 40 route records are a campaign framework, not a finished 40-level game; stage environments and encounters reuse prototype scaffolding.

## Public-preview assets

This recovered source snapshot uses recolored copies of the original built-in placeholder sprite atlas. Supplied character reference sheets, derived character art, and full design-bible PDFs are excluded. The original local ZIP is unchanged.

## Project layout

- `scripts/` — gameplay, AI, encounters, dialogue and simulation
- `scenes/` — reusable scenes
- `data/` — route, story and dialogue JSON
- `assets/` — prototype sprite atlases
- `docs/` — version changelogs

## Validation

Original v1.5 archive CRC passed. Both campaign route lists contain 20 stages. Public-preview asset and runtime validation is recorded separately in VALIDATION.md.

This is a development prototype, not a released commercial game. No third-party sprite pack or permissive license is asserted.
