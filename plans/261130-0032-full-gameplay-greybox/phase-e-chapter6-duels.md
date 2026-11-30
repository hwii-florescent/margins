# Piece E · Chapter 6 + Doodle Duels
Worktree `/Users/hwiii/Github/margins-wt/ch6duels`, branch `gp/ch6duels`.

You own: `game/scripts/chapters/ch6/*`, `game/scripts/chapters/duels/*`, new `game/scripts/core/scoreboard.gd`, tests `game/tests/test_ch6*.gd`, `game/tests/test_duel*.gd`, `game/tests/test_scoreboard.gd`.

Build (docs/02 "Chapter 6" and "Doodle Duels"), replacing the placeholder builders:
- **Chapter 6 · A New Page, 2–3 rooms.** Both ride a giant paintbrush through a white world. One steers (move stick drives the brush along/over a course), one paints (aims and shoots color at blank shapes to restore them; restored shapes become platforms/bridges the brush needs). They swap seats at a swap point halfway. The final stroke needs both players holding RT together for ~1.5 s. Goal = final stroke done. Tests: playthrough with simulated input; "the final stroke fails with one player holding"; steering alone can't pass a blank gap.
- **Giant tic-tac-toe duel:** a 3x3 board of floor tiles; players take turns; on your turn stand on a free tile and press tool to claim it (X for Wren ▲ orange, O for Ollie ● blue). Win/draw detection; then `level.result_text` shows the winner and the running scoreboard, and `game_state.complete()`.
- **Hopscotch race duel:** two side-by-side courts of numbered squares; hop on each square in order (jump onto it); first to the end wins; skipping a square sends you back to the start.
- **Scoreboard** `scoreboard.gd`: persistent WREN vs OLLIE wins in `user://scoreboard.json` (path overridable for tests so tests never touch the real file); shown in each duel's result_text like "WREN 3 vs. OLLIE 2".
- Tests: duel rules (win lines, draw, turn order, hopscotch order) as unit tests, one full simulated-input duel each, scoreboard save/load.
- Online contract: entities in group "net_sync", net_get/net_set for state-driven looks.

## Rules for every piece
- Work only in your worktree; first `cd` there. Godot 4.7.2 is on PATH as `godot`. Read plan.md (the contract) first, then the existing code you build on.
- Gray-box quality: simple meshes from Looks/Palette, readable ▲/● cues, levels as data. Gameplay over polish.
- Every co-op challenge must be impossible alone; prove at least one per chapter in a test.
- Commit early and often on your branch. Full test suite must pass before your final commit.
- Hard stop for new work: **03:15 ET**. Then commit what passes, write your notes file, and `perch report`.
- Out of scope: final art, audio, story, bosses/set pieces for Chapters 2–6, double jump, manual aim, online (except piece F).
- Never push, merge, rebase other branches, or edit files another piece owns. If you need a change in someone else's file, say so in your report instead.
- Stop and report blocked only for a failure you can't explain after real diagnosis.
