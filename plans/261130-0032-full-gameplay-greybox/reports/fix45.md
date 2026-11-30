# fix45: solo bypasses in Chapters 4 and 5

Branch gp/fix45, based on 022ee4f. Findings covered: B4 (Chapter 4 ink gate, Chapter 5 swap wall), B5 (Chapter 4 page ends) and B7 (test_ch4_sim.gd:154, test_ch5_sim.gd:113).

## What changed
- `game/scripts/chapters/ch4/build.gd`: new `OVERHANG := 4.0`. The page now runs 4 m past both ends of the floor (z 8 to -80, where the floor runs 4 to -76). Ollie's ink gate now runs from the page to x = 9, which is 4 m past his lane's open edge at x = 5.
- `game/scripts/chapters/ch5/build.gd`: the swap wall is 18 m wide (x -9 to 9), 4 m past both open floor edges. The swap still disables its whole collider.
- Going round any of these ends now takes a jump out and back of about 2 × (4 + 0.45) ≈ 8.9 m at the same height. One player's best flat reach is 5.96 m, so the margin is about 2.9 m (the brief asks for at least 1.5 m).

## Tests
- New file `game/tests/test_ch4_solo_sim.gd`:
  - Rhythm crossing: `solo_can_cross` from beat 1 to beat 3 (10 m, same height).
  - Ink gate: `solo_can_go_around` at edge x = 5 and at x = 9.
  - Room 2's light gap: `solo_can_cross` for each lane (10 m), with no shadow bridge and no ink bridge.
- New file `game/tests/test_ch4_page_sim.gd`: Wren tries to get round each end of the page into Ollie's lane, at the old floor end and at the new page end. The probe is a port of the reviewer's exp_page.gd, run in both directions. It is its own file because the runner's 150 s watchdog counts game time (about 9000 physics frames), and the solo file already uses about 6000.
- New file `game/tests/test_ch5_solo_sim.gd`:
  - Swap wall: `solo_can_go_around` on both sides, at x = ±5 and x = ±9.
  - Line gaps: `solo_can_cross` from an inked first line to the far ledge (10 m), and from the ledge onto an inked second line (10.5 m).
- Removed the weak checks:
  - `_best_solo_jump` (no dash) in test_ch4_sim.gd.
  - Ollie walking into the gate in `test_wren_alone_cannot_climb`, which was called `..._and_ollie_alone_cannot_pass_the_gate`.
  - `test_one_friend_alone_is_held_at_the_swap_wall` in test_ch5_sim.gd.
- Both start-to-goal playthroughs (test_ch4_sim, test_ch5_sim) still pass.

## Proof that the tests catch the bypasses
- With the fix reverted (OVERHANG = 0, the old flush geometry), the gate, page and swap-wall tests fail:
  - Ink gate at x = 5.
  - Page at z = 4 and z = -76.
  - Swap wall at x = 5 and x = -5.
- On the old geometry, the swap-wall probe at x = 9 also got past. The run past the wall's end crossed the checkpoint zone behind the wall, and the respawn then put the player past it.
- Gap tests: with the gaps shortened to 5 m (rhythm, light gap, and both Chapter 5 line distances), every gap test failed as it should. The real gaps (10 m and 10.5 m) hold.
- Full suite `tools/run-godot-tests.sh`: 47 test files passed, 0 failed.

## Not changed (outside this piece)
- N2: Wren can click Ollie's ink gate from the cliff base. Both players are still needed.
- One player alone activates a checkpoint, and the respawn puts them at it. This is not exploitable once the walls hold, but worth knowing.
