# Piece A · Shared moves + Prologue — notes

Branch `gp/moves`. Full suite green in the worktree (22 test files, 0 failed).

## Controls

| Action | Pad | Keyboard P1 (Wren) | Keyboard P2 (Ollie) |
|---|---|---|---|
| Move | Left stick / D-pad | WASD | Arrows |
| Jump (hold = glide) | A | Space | Right Shift |
| Tool | **RT only** (RB removed) | E | / |
| Dash | B | Q | . (period) |
| Grab / throw / hold | X | F | ; (semicolon) |
| Ping | RB | R | ' (apostrophe) |

A test checks that no two keyboard bindings of any player action collide.

## Moves (`game/scripts/game/player.gd`, `game/scripts/game/moves/*`)

- **Dash**: tap for a flat burst along facing (13 m/s for 0.16 s ≈ 2 m), then back to run speed with no
  slide-out. Cooldown 0.8 s. In the air: one dash per jump, no gravity during the burst. Not while carrying,
  holding a heavy object or climbing. Tested: a run-up + coyote jump + dash (at take-off or at the apex) + glide
  still can't cross any 10 m Chapter 1 gap (`test_moves_dash.gd`; `test_solo_bypass_sim.gd` left untouched).
- **Grab / carry / throw**: press grab next to a body in group `"carriable"` (≤1.2 m, in front) to lift it over
  your head; press again to throw it (6 m/s forward + 4 m/s up). Hands full = **no jump, no dash**.
  Being knocked down drops it. `moves/carriable.gd` is a RigidBody3D on physics layer 3 (bit value 4):
  players walk through carriables, so they are never a step stool. Fallen below y −12, it returns home.
- **Heavy objects**: group `"heavy"` (`moves/heavy.gd`, CharacterBody3D, solid on layer 1). Moves at 2.5 m/s
  only while both players hold grab within 0.9 m of it and walk the same way (dot ≥ 0.7). Holders walk at 2.5 m/s.
- **Ladder** (`moves/ladder.gd`): climb by pushing forward into it, but only while the *other* player holds
  grab within 1.6 m of its base or its top. Turns yellow while held; shows "▲ hold ●" otherwise.
- **Revive**: `knock_down()` lays the player flat (no move/jump/tool/grab). The partner within 1.5 m holding
  grab for 2 s revives them; a 12-segment ring over the downed player fills; letting go resets it.
  Both downed = both respawn at the active checkpoint (counts 2 respawns). Lava respawns as before.
- **Ping**: drops the player's marker (Wren orange ▲, Ollie blue ●, drawn through walls) on the tool's current
  target, else where a ray 20° below facing hits (14 m), for 3 s. One per player; a new ping moves it.

Contract additions for other pieces:
- Players are in groups `"players"` and `"net_sync"`; `player.net_get/net_set` carry `downed`, revive
  progress and facing. Ping markers (`Wren/Ping`, `Ollie/Ping`, top_level) and all prologue props are in
  `"net_sync"` too.
- Useful player API: `grab_held()`, `partner()`, `carrying`, `holding_heavy`, `climbing`, `throw()`,
  `ping()`, `revive_progress`, `dash_cooldown`.

## Prologue · The Attic (`game/scripts/chapters/prologue/*`, data in `build.gd` `data()`)

1. **The trunk**: a 1.7 m ledge (standing jump ≈ 1.06 m). Both grab the trunk (0.8 m tall, starts 9.5 m from the
   ledge) and push it against the ledge, then jump trunk → ledge.
2. **The ladder**: a 4.5 m wall. Ollie holds the ladder at the base while Wren climbs; then Wren holds it from
   the top while Ollie climbs.
3. **The blackout**: a 13.6 m dark pit (lava zone below). The flashlight (carriable lamp) shines only while
   carried, radius 12 m; it reveals three hidden stepping stones (2.4 m deep, 1.6 m gaps). The carrier can't
   jump, so the other one hops across and steps on the far switch, which lowers a full-width bridge for the
   carrier. Goal: both at the attic window.

Checkpoints: start, the ledge, the top of the ladder wall. No checkpoint on the far side of the pit, so a fall
never carries the lamp-holder across.

Tests (`test_prologue_sim.gd`): full start-to-goal playthrough with simulated input only, plus solo proofs:
the trunk won't move for one player, no hop/dash/glide off the unmoved trunk or the floor reaches the ledge,
the ladder can't be climbed alone (self-held or held from afar), and alone the dark path can't be crossed
(no light without carrying, carrying can't jump, a thrown lamp goes dark).

## What's partial / for others

- docs/08-prototype.md and README still say "RT or RB" for the tool; RB is ping now (orchestrator owns docs).
- The HUD shows nothing about downed/revive or carrying (hud.gd belongs to piece F); the 3D ring and markers do.
- No hazard in the Prologue knocks players down; revive is covered by `test_moves_revive.gd`.
- The blackout is lit-by-radius gray-box logic plus an OmniLight3D; there is no real darkness pass.
