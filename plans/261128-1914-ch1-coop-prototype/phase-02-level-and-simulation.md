---
phase: 2
title: "Phase 2: Level-And-Simulation"
status: pending
priority: P1
effort: "7h"
dependencies: [1]
---

# Phase 2: Level and Simulation

## Goal
Build the playable world (players, tools, drawings, rooms, respawn, goal) and prove every room, and the whole chapter, works through simulated controller input only.

## Rules for all gameplay code <!-- Red Team: finding 12 -->
- All gameplay time advances in `_physics_process` with the fixed delta; nothing gameplay-related uses `_process` or wall-clock timers.
- Simulation tests count physics frames; they never sleep.

## Files to Create / Modify
- Create: `game/scripts/game/player.gd`: CharacterBody3D; run, jump, hold-to-glide, coyote time; **movement relative to the level's forward axis (−Z)**, matching the fixed-yaw cameras; reads only its own `pN_*` actions. Double jump is a non-goal for the prototype. <!-- Red Team: finding 11, 8 -->
- Create: `game/scripts/game/drawing.gd`: Node3D that **owns** its `drawing_state`, `motion` and a child **AnimatableBody3D** (sync-to-physics on). `motion.advance()` is called only while `is_moving()`. Collision is on only while `is_solid()`. `fade()` disables collision first, then resets motion. <!-- Red Team: finding 9 -->
- Create: `game/scripts/game/caterpillar.gd`: body length and collider = `progress × span`; `span = gap + 1 m`; dwell at full length
- Create: `game/scripts/game/bird.gd`: platform moving ground ↔ ledge top (carries riders)
- Create: `game/scripts/game/cloud.gd` + `flower.gd`: rain while awake; flowers below grow toward staggered max heights, and stop when the cloud is frozen
- Create: `game/scripts/game/crayon_tool.gd`: Wren's tool; **owns the single `crayon_rules` instance** (the HUD gets a reference)
- Create: `game/scripts/game/kazoo_tool.gd`: Ollie's tool
- Create: `game/scripts/game/checkpoint.gd`, `lava.gd`, `goal.gd`, `game_state.gd` (respawns, timer, completion)
- Create: `game/scripts/level/level_data.gd`: rooms as data (positions, sizes, drawings, timings, checkpoints)
- Create: `game/scripts/level/level_builder.gd`: builds nodes from `level_data`
- Create: `game/tests/sim_helpers.gd`: builds a fresh level per test, presses and releases actions, steps N physics frames
- Create: `game/tests/test_room1_sim.gd`, `test_room2_sim.gd`, `test_room3_sim.gd`, `test_room4_sim.gd`, `test_solo_bypass_sim.gd`, `test_respawn_sim.gd`, `test_goal_sim.gd`, `test_chapter_playthrough_sim.gd`, `test_drawing_node.gd`

## Tuning (initial values, all in `level_data.gd` / `player.gd`)
| Value | Setting | Why |
|---|---|---|
| Run speed / jump velocity / gravity | 5.5 m/s, 6.5 m/s, 20 m/s² | Apex ≈ 1.06 m, so 0.9 m steps are climbable |
| Glide max fall speed | 2.0 m/s | Longest solo jump + glide ≈ 5 m |
| Lava gap width | 8 m | ≥ 1.5 × the longest solo jump, so no one crosses alone <!-- Red Team: finding 8 --> |
| Caterpillar span / cycle | 9 m; extend 1.6 s, full-length dwell 1.2 s, retract 1.6 s, curled dwell 0.6 s | A freeze window of over 1 s <!-- Red Team: finding 7 --> |
| Bird | ground ↔ 6 m ledge; up 3 s, top dwell 1.5 s, down 3 s, bottom dwell 1.5 s | Riders can step off during the dwell |
| Flower max heights | 0.9 / 1.8 / 2.7 / 3.6 m (goal ledge 4.5 m) | Each step is one jump |

## Rooms (along −Z)
1. **Caterpillar bridge** (sequence + timing): 8 m lava gap; color, wake, freeze while it spans the gap.
2. **Bird elevator** (hold & go): 6 m ledge reachable only by the bird; rooms 3–4 sit on top of this plateau.
3. **Two-drawing juggle** (juggle): three 8 m caterpillar gaps separated by 3 m platforms; only 2 colored at once, so Wren recolors ahead. A faded bird can be recolored from the ledge edge, so no one is ever stuck.
4. **Rain-cloud flower stairs** (sequence): the cloud hangs over the flower bed; rain grows 4 flowers into stairs up to the goal ledge.

## Tests Before
The Phase 1 suite and the runner self-check stay green.

## Tests After (simulated controller input only, fixed 60 fps) <!-- Red Team: finding 6 -->
| Test | Proves |
|---|---|
| room 1: inputs color, wake, freeze inside the window, walk across → both reach checkpoint 2 | Room 1 completable |
| room 1: freezing at progress 0.5 leaves the gap open; a colored but curled caterpillar doesn't bridge; the freeze window is ≥ 60 frames | Timing is fair and still co-op <!-- Red Team: finding 7 --> |
| solo bypass: run + jump + full glide off each gap edge lands in lava | Nobody crosses alone <!-- Red Team: finding 8 --> |
| room 2: Ollie riding the bird freezes it at the top via the standing-on rule; both step onto the ledge | Bird room works through the tools |
| room 3: coloring the third caterpillar fades the oldest; Wren on the ledge edge can recolor a faded bird below | Juggle without soft-locks |
| room 4: Ollie wakes the overhead cloud through input; flowers reach their heights; freezing stops growth; both climb to the goal ledge | Rain stairs through the tools |
| drawing node: a COLORED drawing never moves; `fade()` with a rider on it doesn't launch the rider | Single source of truth |
| respawn: falling into lava respawns at the last checkpoint; respawn count +1 | Revive loop |
| goal: both players in the goal zone → `game_state.completed` | Chapter end |
| **chapter playthrough: start → goal using only simulated inputs** | The whole chapter is completable |

## Regression gate
```bash
./tools/run-godot-tests.sh   # all unit + simulation tests pass
```

## Risks
Rider stability on moving platforms: mitigated by AnimatableBody3D with sync-to-physics, floor snap, and the rider test.
