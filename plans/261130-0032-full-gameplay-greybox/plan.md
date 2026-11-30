# Gray-box gameplay for the whole game

Status: in progress · Issue: https://github.com/hwii-florescent/margins/issues/2 · Integration branch: `feat/full-gameplay-greybox`
Deadline: 05:00 America/New_York, 2026-11-30. **Every piece stops new work at 03:15 ET** and reports what is done.

The objective, Done means, scope and constraints are in the issue. This file is the shared contract every piece builds against.

## Pieces (each in its own worktree and branch, one owner per file)

| Piece | Branch | Worktree | Brief |
|---|---|---|---|
| A · Moves + Prologue | gp/moves | ../margins-wt/moves | [phase-a-moves-prologue.md](phase-a-moves-prologue.md) |
| B · Chapter 1 complete | gp/ch1 | ../margins-wt/ch1 | [phase-b-chapter1.md](phase-b-chapter1.md) |
| C · Chapters 2 + 3 | gp/ch23 | ../margins-wt/ch23 | [phase-c-chapters-2-3.md](phase-c-chapters-2-3.md) |
| D · Chapters 4 + 5 | gp/ch45 | ../margins-wt/ch45 | [phase-d-chapters-4-5.md](phase-d-chapters-4-5.md) |
| E · Chapter 6 + Doodle Duels | gp/ch6duels | ../margins-wt/ch6duels | [phase-e-chapter6-duels.md](phase-e-chapter6-duels.md) |
| F · LAN online | gp/online | ../margins-wt/online | [phase-f-online.md](phase-f-online.md) |
| G · Character animation | gp/anim | ../margins-wt/anim | [phase-g-character-animation.md](phase-g-character-animation.md) |
| H · Orbit cameras | gp/camera | ../margins-wt/camera | [phase-h-orbit-cameras.md](phase-h-orbit-cameras.md) |

## Shared contract (already on the integration branch)

- **Registry** `game/scripts/chapters/registry.gd`: menu order and the builder script for every id
  (prologue, ch1, ch2 … ch6, duel_tictactoe, duel_hopscotch). Each builder has `static func build() -> Node3D`.
  `Registry.build(id)` sets `level.id` and `level.title`. Do not edit the registry; replace your own builder file.
- **Level root** `game/scripts/level/level.gd`: `players` ("p1" Wren, "p2" Ollie), `drawings`, `by_name`,
  `game_state` (checkpoints, respawn, complete), `result_text` (results screen override, e.g. a duel winner),
  `wire_zone` for "lava", "checkpoint" and "goal" zones. Both players in the goal zone completes the level.
- **Builder helpers** in `game/scripts/level/level_builder.gd` (static): `new_level()`, `spawns(floor_y, z)`,
  `add_players(level, {"p1": tool_or_null, "p2": tool_or_null})` (call after checkpoints are added),
  `box_body(center, size)`, `mesh_instance(mesh, material, position)`, `goal_flag(base)`,
  `add_zone(level, parent, kind, {"center", "size"}, index)`, `add_drawing(level, parent, node, name)`,
  `placeholder()`. Their signatures are frozen; piece B owns the Chapter 1 parts of this file only.
- **Tools** extend `game/scripts/game/tool.gd` (aim assist via `current_target(player)`, `use(player)`,
  `_is_valid`, `_apply`), set `display_name` in `_init`, and may override `hud_text()` (first line = tool name).
  The player calls `tool.use(self)` when `<id>_tool` is pressed. A tool that needs hold or charge reads
  `Input.is_action_pressed(player.player_id + "_tool")` in its own `_physics_process`. Tool targets can carry a
  `CueMarker` (`game/scripts/render/cue_markers.gd`) as meta "marker" for the yellow target ring, or their own cue.
- **Cue language**: anything for Wren is orange with a ▲, anything for Ollie is blue with a ● (Palette keys "wren", "ollie").
- **Player** (`game/scripts/game/player.gd`): `player_id`, `tool`, `facing`, `standing_on`, `teleport()`,
  `eye_position()`, `downed` + `knock_down()` / `revive()` (an Eraser or hazard calls `knock_down()`; piece A adds the
  partner revive). Only piece A edits player.gd and input_setup.gd.
- **Input actions** per player: `<id>_left/right/forward/back/jump/tool`; piece A adds `<id>_dash`, `<id>_grab`, `<id>_ping`.
  Gamepad: A jump, B dash, X grab, RT tool, RB ping. Tests drive actions with `Input.action_press/release` only.
- **Online sync** (piece F): the host simulates, the client mirrors. Builders must be deterministic (no unseeded
  randomness, stable node names). Put every moving or stateful entity in group `"net_sync"`; the net layer syncs its
  global transform and visibility, plus `net_get() -> Dictionary` / `net_set(d: Dictionary)` when the entity has them.
  Implement those two for anything whose look depends on state (colored, open, cut, lit...).
- **Tests**: one file per area, `game/tests/test_<area>.gd`, extending `res://tests/support/test_case.gd`. For simulated
  play, reuse the generic helpers of `tests/support/sim.gd` (`step`, `tap`, `wait_until`, `walk_until`, `walk_to_z`)
  by setting `sim.level = own(Registry.build("<id>"))`; do not edit sim.gd (piece B owns it). Each chapter needs a
  start-to-goal playthrough driven only by simulated input, and at least one check that a player alone can't finish
  a co-op room. Run `tools/run-godot-tests.sh` (all) or with your files; it must end with 0 failed.
- **Files nobody but the owner touches**: main.gd (F), hud.gd (F), registry.gd (orchestrator), README/docs (orchestrator).
  Each piece writes its player-facing notes (controls, rooms, tuning) to `plans/261130-0032-full-gameplay-greybox/reports/<piece>.md`.

## Done for a piece

Code committed on the piece branch (conventional commits, no AI references), full test suite green in the worktree,
notes file written, then `perch report --outcome succeeded|failed|blocked --files <changed paths> <summary>`.
Do not push, merge, or touch other branches.
