# Piece E · Chapter 6 + Doodle Duels: notes

Branch `gp/ch6duels`. Full suite: 22 test files, 0 failed (`tools/run-godot-tests.sh`).

## Chapter 6 · A New Page (`game/scripts/chapters/ch6/`)

Both players ride a giant paintbrush through a white world. The brush pins both riders to its seats every physics tick, so nobody walks or falls; their sticks and RT drive the brush instead.

**Controls**
- Steerer (back seat, on the handle): move stick drives the brush forward/back and sideways.
- Painter (front seat, over the bristles): RT shoots their color at the blank shape in front (normal aim assist; the stick turns the aim). The bristles show the painter's color.
- Final stroke: both hold RT together for 1.5 s. Letting go resets it. HUD shows the percentage.
- HUD line under each name says "Steering" or "Painting". Blank shapes carry the painter's sign (orange ▲ for Wren, blue ● for Ollie) and the yellow target ring.

**Rooms** (progress along −Z; the course is data in `build.gd` GROUNDS and SHAPES)
1. Wren steers, Ollie paints. `bridge_1` (centered) and `bridge_2` (offset to x = +3, so the steerer has to line up with it).
2. Swap point at z = −42 swaps the seats (and is checkpoint 1). Ollie steers, Wren paints the `hill` (a ramp up to y = 3) and the `cloud` (offset to x = −2).
3. Final stroke at z = −78 under a blank sun: both hold RT; every shape, the floors and the sun come back in color, and the chapter completes.

**Why it's co-op only:** the brush rolls only where both its tip and tail have ground or a painted shape under them, so a blank gap stops it; only the painter's tool paints; the steerer's stick is the only thing that moves it; the final stroke needs both triggers.

**Tuning** (`brush.gd`): SPEED 6 m/s, STRAFE_SPEED 4 m/s, HALF_LENGTH 1.6 m, STROKE_TIME 1.5 s. Painting reach is the shared aim assist (9 m, 50° cone).

## Doodle Duels (`game/scripts/chapters/duels/`)

**Giant tic-tac-toe.** A 3x3 board of 3 m floor tiles. Wren goes first. On your turn, stand on a free tile and press RT (chalk) to claim it: Wren gets an orange X with a ▲, Ollie a blue O with a ●. A big ▲ or ● over the board shows whose turn it is; the HUD says "Your turn" or "Wait". Three in a row wins, a full board is a draw.

**Hopscotch race.** Two courts side by side (Wren left, Ollie right), squares 1–8, each a 0.45 m-high block you have to hop onto (you can't walk up). Landing on your next square lights it in your color. Landing past it (a skipped square) sends you back to the start. First to land on square 8 wins. Tuning in `hopscotch_course.gd`: PITCH 2.4 m, DEPTH 1.6 m, so a careful hop is one square and a full-speed gliding leap skips one.

**Result screen.** Both duels set `level.result_text` to e.g. "WREN wins!\nWREN 3 vs. OLLIE 2" (or "It's a draw!" with the score) and call `game_state.complete()`.

**Scoreboard** (`game/scripts/core/scoreboard.gd`). Wins are saved in `user://scoreboard.json`. `Scoreboard.path` can be overridden, and the tests point it at scratch files and put it back. A missing or corrupt file reads as 0–0.

## Online contract

These are in group `net_sync` and have `net_get`/`net_set`: the brush (`Brush`: steerer, swapped, final, done, hold), every paint shape (painted), the tic-tac-toe `Board` (cells, turn) and the hopscotch `Course` (progress, winner). Node names are fixed and nothing is random. The brush and course use `process_physics_priority = 10` so they run after the players.

## Tests

- `test_ch6_brush.gd`: a playthrough driven only by simulated input; steering alone can't pass a blank gap (and the steerer's RT doesn't paint); the final stroke fails with one player holding, fails if they let go early, and succeeds after 1.5 s together; a net state round trip.
- `test_duel_rules.gd`: every winning line, a draw, turn order, taken cells, no moves after a win, hopscotch order, skipping.
- `test_duel_tictactoe.gd` and `test_duel_hopscotch.gd`: a full duel driven only by simulated input; a draw on the board; the long hop that skips a square sends the player back.
- `test_scoreboard.gd`: save and load, result lines, a corrupt file.

## Partial / notes for integration

- Chapter 6 has two rooms plus the final stroke (the brief allowed 2–3). It has no hazards, so it never respawns.
- `main.gd` (piece F) needs no change. The paint shapes are in `level.drawings` with a `marker` meta that has `set_highlight`, so the existing target ring works.
- The duels give the players their own chalk tool (tic-tac-toe) or hands only (hopscotch). The Paint-off duel from Chapter 6's row in docs/02 was not in this brief and isn't built.
