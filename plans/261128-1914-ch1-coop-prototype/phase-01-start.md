---
phase: 1
title: "Phase 1: Start"
status: pending
priority: P1
effort: "5h"
dependencies: []
---

# Phase 1: Integrity Gate, Project Setup and Game Core

## Goal
Verify the Godot download, create the Godot project, and build the pure game-logic core (rules with no rendering) behind a test runner that cannot pass by accident.

## Step 0: Integrity gate (before Godot runs even once) <!-- Red Team: finding 1, 15 -->
1. The user opens the official `SHA512-SUMS.txt` of the 4.7.2-stable release on GitHub (`godotengine/godot-builds`) on their own computer and sends back the lines for `Godot_v4.7.2-stable_linux.x86_64.zip` and `Godot_v4.7.2-stable_export_templates.tpz`.
2. Compare the editor line with the downloaded zip's SHA-512 (`9aa00f7a…c59ed54c65`). Record the result and both official hashes in plan.md.
3. **Match:** symlink `/root/.local/bin/godot` → the verified binary, then the user adds the permission rules. **Mismatch or no check:** delete the download and switch to building on the user's Mac.
4. Every script resolves Godot as `${GODOT:-godot}` and refuses to run unless `--version` starts with `4.7.2.stable`.

## Files to Create / Modify
- Modify: `.gitignore`: `.godot/`, `build/`, `node_modules/`, `test-results/`, `playwright-report/` (before Godot's first run; `*.uid` files are committed, as Godot recommends) <!-- Red Team: finding 5 -->
- Create: `game/project.godot`: Compatibility renderer, autoloads, window 1600×900, physics 60 Hz
- Create: `tools/run-godot-tests.sh`: runs `--import` once, then **each test file in its own Godot process** with `--headless --fixed-fps 60`, wrapped in `timeout 180`; a file fails on non-zero exit, timeout, or any `SCRIPT ERROR` / `Parse Error` / `ERROR:` line; prints a summary; `--self-check` mode proves the runner <!-- Red Team: finding 2, 12 -->
- Create: `game/tests/run_test_file.gd` (extends SceneTree): starts in `_initialize()`, awaits one frame so autoloads are ready, loads the file given after `--` (load failure = fail), **awaits** every `test_*` method, fails any test with zero asserts, registers an `OS.add_logger` logger so script errors fail the run, frees each test's nodes with `free()` and releases all input actions between tests
- Create: `game/tests/test_case.gd`: base (`extends Node`, no `class_name`) with `assert_eq`, `assert_true`, `assert_near`, `wait_physics_frames(n)`
- Create: `game/tests/_selfcheck/`: planted failures (failed assert, runtime error, hang, zero asserts, parse error); `--self-check` passes only if all five fail
- Create: `game/scripts/core/drawing_state.gd`: the **single source of truth**: OUTLINE → COLORED(asleep) → AWAKE ↔ FROZEN; `color()`, `fade()`, `toot()`, `is_solid()`, `is_moving()` <!-- Red Team: finding 9 -->
- Create: `game/scripts/core/motion.gd`: extend → dwell at full → retract → dwell curled, as a function of time; `advance(dt)` and `reset()`; knows nothing about freezing
- Create: `game/scripts/core/crayon_rules.gd`: max 2 colored drawings; coloring a third fades the oldest
- Create: `game/scripts/core/targeting.gd`: tool aim assist: (1) best target in a forward cone (±50° horizontal, ±80° vertical, 9 m); (2) else the drawing the player stands on; (3) else nearest within 4 m. Filters by what the tool can affect <!-- Red Team: finding 6 -->
- Create: `game/scripts/core/input_setup.gd` (autoload): actions `p1_*` / `p2_*` (move, jump, tool) plus `start` and `confirm`, which no player action shares. Gamepads join dynamically (first A press claims Wren, then Ollie); rebinding on `joy_connection_changed`; left stick/D-pad move (0.2 deadzone), A jump/glide, RT or RB tool, Start = start/pause. Keyboard fallback: P1 WASD/Space/E, P2 arrows/Right Shift//, Enter = start <!-- Red Team: finding 13 -->
- Create: `game/scripts/core/palette.gd` (autoload): loads `res://data/palettes.json`; `color("wren")` for core/player tokens and `color("ch1.Apple Red")` for chapter swatches (the same keys as `tools/blender/build_scenes.py`); unknown keys raise an error <!-- Red Team: finding 14 -->
- Create: `tools/sync_palette.py`: copies `design/palettes.json` → `game/data/palettes.json`
- Create: `game/tests/test_drawing_state.gd`, `test_motion.gd`, `test_crayon_rules.gd`, `test_targeting.gd`, `test_input_setup.gd`, `test_palette.gd`

## Tests Before
Greenfield code. The runner is proven first: `./tools/run-godot-tests.sh --self-check` must report all five planted failures as failures.

## Tests After (write each test first, watch it fail, then implement)
| Test | Behavior |
|---|---|
| OUTLINE: `toot()` does nothing; not solid | Kazoo only works on colored drawings |
| `color()` → COLORED (solid, not moving); `toot()` → AWAKE (moving); `toot()` → FROZEN (solid, not moving); `toot()` → AWAKE | Wake / freeze toggle; asleep drawings never move |
| `fade()` from any state → OUTLINE | Crayon eviction |
| motion: progress follows extend / dwell / retract / dwell with configured times; `reset()` → 0 | Timing curve |
| crayon: color A, B, C → A faded, colored = [B, C]; recoloring a colored drawing evicts nothing | Max 2, oldest evicted |
| targeting: picks in-cone target; overhead target within ±80°; falls back to standing-on target; ignores invalid, behind, out of range | Aim assist works for bird and cloud rooms |
| input: all actions exist; `start`/`confirm` share no events with player actions; claiming device 3 binds `p1_*` to device 3; a disconnect marks the slot "waiting to rejoin" | Gamepads join and rejoin |
| palette: `color("wren")` = `#FF8A3D`; `color("ch1.Apple Red")` = `#E63A35`; unknown key errors; game copy equals `design/palettes.json` | One source of truth for colors |

## Refactor
None (new code). Core scripts stay free of scene-tree dependencies.

## Regression gate
```bash
./tools/run-godot-tests.sh --self-check && ./tools/run-godot-tests.sh   # both exit 0
```

## Risks
Godot runs only after the integrity gate passes and the user adds the permission rules.
