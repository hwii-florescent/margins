# Piece G · Character animation — notes

Status: done. Full suite green in the worktree (28 test files, 0 failed).

## What players see

Both gray-box figures now have arms with round paper hands; silhouettes are unchanged (Wren: orange
triangle + pointy bangs, Ollie: blue circle + curly hair). An `Animator` node under each player
(`game/scripts/render/character_animator.gd`) poses them procedurally, on twos (12 poses a second),
with squash and stretch and no tweening:

| State | Pose |
|---|---|
| idle | breathing bob (slight vertical stretch), arms swaying a little |
| walk / run | legs and opposite arms swing, body bobs and leans; all scaled by speed |
| jump | squash on takeoff (first 0.08 s), stretch while rising, arms up |
| fall | slight stretch, arms flailing up |
| glide (hold jump) | arms out like paper wings, gentle side sway |
| land | short squash (0.12 s) after at least 0.15 s in the air |
| dash | strong forward lean, stretched along the dash, three crayon speed streaks in the player's color that redraw every pose |
| carry | both arms up holding the object overhead, legs walk |
| push (holding a heavy) | arms forward, lean in, legs walk |
| climb | alternating arms and legs while moving on the ladder |
| downed | lying flat on the floor, see-through |
| revived | still lying down, flickers solid more often as the revive fills, arms wiggle |

No new controls.

## Tuning (top of character_animator.gd)

`STEP` 1/12 s per pose, `STRIDE` 2.6 rad of leg phase per metre, `RUN_SPEED` 5.5 (full swing),
`LAND_TIME` 0.12 s, `TAKEOFF_TIME` 0.08 s, `MIN_AIR_FOR_LAND` 0.15 s. Pose amplitudes are inline in `_pose()`.

## How it works / contract notes

- Speed and vertical speed come from the change in global position every physics tick (smoothed; jumps
  over 3 m are treated as teleports), on host and client alike. Air time is counted from the floor flag.
- The animator runs with `PROCESS_MODE_ALWAYS`, so it keeps posing on the online client mirror, where
  the level's processing is disabled.
- `player.gd`: `_build_visual` now builds named pivots (`Visual/Body`, `Body/LegL|LegR` at the hips,
  `Body/ArmL|ArmR` at the shoulders, `Body/Head`, `Visual/Streaks`). `Visual` keeps its yaw and downed
  roll exactly as before (piece F's snapshot reads `Visual.rotation.y`). Added read-only getters
  `is_dashing()`, `is_gliding()` and `anim_flags()`; `net_get()` now also carries `floor`, `carry`,
  `heavy`, `climb`, `dash`, `glide`, `revived`, and `net_set()` keeps them for the animator on the client.
  No movement or physics line changed.
- The downed fade swaps each part to a translucent copy of its material: the project uses the
  Compatibility renderer, which ignores `GeometryInstance3D.transparency`.

## Tests

`game/tests/test_character_animator.gd` (6 tests, simulated input only): parts exist on both figures;
idle → walk → idle, with the leg pose changing over time in about 12 steps a second; jump → glide → fall
→ land squash; dash with streaks; carry with arms up; downed (faded) → being revived → idle (solid); and an
online-client mirror (level processing disabled) that animates walk from position changes alone and
glide, dash and downed from `net_set()` flags.

## Partial / for others

- Piece F: the client gets the new flags only if the snapshot keeps calling `net_get()`/`net_set()` on
  players (it does on `gp/online` today, since players are in `net_sync`).
- Piece H (orbit cameras) changes the movement basis; the animator only reads position and flags, so it
  should need no change. `Visual` yaw still comes from `facing` in player.gd.
- Line boil on the figures and chapter-specific skins are out of scope.
