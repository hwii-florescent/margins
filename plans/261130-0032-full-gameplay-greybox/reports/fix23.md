# fix23: solo-bypass fixes, Chapters 2 and 3

Branch gp/fix23 (base 022ee4f). Full suite `tools/run-godot-tests.sh`: 48 files passed, 0 failed. Both start-to-goal
playthroughs (Chapter 2 and Chapter 3) still finish with two players and 0 respawns.

## What changed

| Finding | Site | Fix |
|---|---|---|
| B1 | Ch2 room 1 flap gap and room 4 castle gap (8 m, level) | No layout change. The base commit's dash rule already holds them (solo reach 5.96 m + 1.5 m = 7.46 m < 8 m). They are now tested with `solo_can_cross`. |
| B2 | Ch2 zipline relay legs (3.5 m drop) | Both legs widened from 12 m to 14 m (reach 12.39 m + 1.5 m = 13.89 m). The platforms after each leg start 2 m later (`[-66,-76]`, `[-90,-96]`) and keep their far ends, so room 4 is unchanged. The zipline ends move with them (-68, -92.5). Checkpoint 4's zone is now `[-90,-96]`. Wren's tape shots stay within the 18 m RANGE (about 17.2 m). |
| B3 | Ch3 gutter | Widened from 14 m to 16 m (far edge -22 → -24). The floor after it is `[-24,-66]`. The gutter bridge resizes itself. |
| B4 | Ch2 relay door walls, Ch3 magenta gate, Ch3 hull | One shared rule: `Parts.EDGE_WING := 4.0` (ch2/parts.gd). Each wall runs 4 m past both open side edges, out over the void. Going out around its end and back in is at least 2 × (4 m + capsule) ≈ 8.7 m, well past a 5.96 m solo jump. `_door_wall` widens its side slabs. The gate and hull SwitchBlocks are WIDTH + 2 × EDGE_WING wide, and the whole block still goes away when its switch fires. |
| B7 | test_ch2_solo_sim.gd, test_ch3_playthrough_sim.gd:29 | `best_solo_jump` replaced with `solo_can_cross`, `solo_can_go_around`, and a new Ch3 helper. |

## Tests (new or rewritten)
- test_ch2_solo_sim.gd: Wren around the flap and Ollie with the flap dangling (room 1), and the castle gap. All use `solo_can_cross`.
- test_ch2_relay_solo_sim.gd (new): with both doors already cut, neither relay leg can be jumped.
- test_ch2_doors_solo_sim.gd (new): both door walls, both sides, `solo_can_go_around` at the wall's real end (x = ±9).
- test_ch3_gutter_solo_sim.gd (new): `Ch3Sim.ollie_gutter_reach()`. Ollie stands at the very edge, shouts, and rides the bubble until age 5.4 s (the latest take-off before the 6 s pop). He then runs every dash/jump timing of `solo_can_cross` off the far rim. The helper returns the farthest z he reaches while still above floor height, and the test requires him to fall at least 1.5 m short of the far edge.
- test_ch3_gates_solo_sim.gd (new): the gate and the hull, both sides, `solo_can_go_around`.
- test_ch3_playthrough_sim.gd: adds "Wren alone can't cross the gutter".
- The solo checks are split over several files because the runner's 150 s watchdog counts game time. One `solo_can_cross` costs about 1.6–2.3 k frames, one `solo_can_go_around` about 1.2 k, and the gutter sweep about 5 k.

## Measured
- Ollie's best reach off his own bubble, after the base commit's dash fix, is z -21.17. The rim is at about z -10.6 and he takes off 2.6 m above the floor. With the old 14 m gutter that left 0.83 m to the edge, so B3 was closed in practice but under the 1.5 m margin. The 16 m gutter leaves 2.83 m. The reviewer's chain (exp_c3.gd's dashjump) gives the same trajectory frame for frame; its -21.07 came from a start 0.1 m further back.
- Before the fix: relay legs crossable alone (both), door walls / gate / hull jumpable around (all four sites, both sides).

## Each test fails when its bypass comes back (checked by temporarily reverting, not committed)
- EDGE_WING = 0: the doors test fails 4/4 and the gate/hull test fails 4/4.
- Relay legs back to 12 m: the relay test fails on both legs.
- Gutter back to 14 m: the gutter test fails (z -21.17 is within 1.5 m of -22).
- Base commit's player.gd dash rule reverted: the room 1 (both), castle gap, relay and gutter tests all fail (that gutter run reached z -23.49).

## Notes
- The wings hang out over the void at x = ±5…±9. That's fine for a gray box, but the art pass may want to dress them as cardboard side flaps or panel frames.
