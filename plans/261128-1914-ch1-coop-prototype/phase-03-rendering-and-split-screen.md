---
phase: 3
title: "Phase 3: Rendering-And-Split-Screen"
status: pending
priority: P1
effort: "5h"
dependencies: [2]
---

# Phase 3: Rendering, Split-Screen and Game Flow

## Goal
Make the prototype readable and charming (split-screen cameras, crayon look, clear Wren/Ollie cues, HUD) and give it a game flow: title → join → playing → complete.

## Files to Create / Modify
- Create: `game/scenes/main.tscn` + `game/scripts/main.gd`: two SubViewports sharing one World3D, side by side. A state machine (`title` → `join` → `playing` → `complete`) prints `MARGINS_READY build=<id>` on load and `MARGINS_STATE <state>` on every change; the build ID is read from `res://data/build_id.txt` (`dev` when absent) <!-- Red Team: finding 10 -->
- Create: `game/scripts/render/follow_camera.gd`: third-person follow camera with smoothing, fixed yaw facing −Z (one per player)
- Create: `game/scripts/render/looks.gd`: toon materials from palette keys (`wren`, `ch1.Grass Crayon`, …), crayon noise detail, inverted-hull ink outline; unknown keys are an error
- Create: `game/shaders/dotted_outline.gdshader`: dashed orange outline for uncolored drawings (Compatibility-renderer features only)
- Create: `game/scripts/render/cue_markers.gd`: orange ▲ above outlines (Wren's cue); blue ● + "Zzz" above sleeping drawings; **blue ● with a pause sign above frozen drawings**; highlight on each tool's current target; kazoo notes <!-- Red Team: finding 6 -->
- Create: `game/scripts/ui/hud.gd`: per-player name, tool, crayon pips (from the crayon tool's `crayon_rules`), respawn count. Title and join screens show gamepad prompts first ("Wren: press A", "Ollie: press A") with keyboard on a second line, plus a "press A to rejoin" overlay when a pad disconnects. Chapter-complete screen shows time and respawns and is dismissed only with `confirm` <!-- Red Team: finding 13 -->
- Create: `tools/capture-screenshots.sh`: runs `xvfb-run -a ${GODOT:-godot} --path game --rendering-driver opengl3 -- --screenshot-tour` (Mesa software GL); saves PNGs to `design/renders/prototype/` (created by the script)
- Modify: `game/scripts/level/level_builder.gd` to attach looks and markers

## Tests Before
The Phase 1–2 suite stays green.

## Tests After
| Test | Proves |
|---|---|
| main: two viewports render the same World3D, each with its own camera following its own player | Split-screen wiring |
| main: state flow title → join → playing → complete, and the printed `MARGINS_STATE` lines match | Game flow + log contract for the web test |
| main: the join screen assigns pads in press order; jump presses can't skip the title or complete screens | Join flow |
| markers: OUTLINE → ▲ only; COLORED-asleep → ● + Zzz; FROZEN → ● pause; AWAKE → none | Cue language |
| HUD: crayon pips equal the crayon tool's colored count | HUD reflects state |
| screenshot tour writes non-empty PNGs (join, room 1, room 2, room 4, complete) | A real render works |

## Verification
- `./tools/run-godot-tests.sh`
- `./tools/capture-screenshots.sh`, then review the PNGs visually: split-screen, ▲/● readable, palette colors correct.

## Risks
Software GL may not support every effect; keep shaders within Compatibility-renderer features. Install Mesa (`libgl1-mesa-dri`) through apt if missing.
