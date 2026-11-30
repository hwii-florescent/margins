# Piece D · Chapters 4 and 5
Worktree `/Users/hwiii/Github/margins-wt/ch45`, branch `gp/ch45`.

You own: `game/scripts/chapters/ch4/*`, `game/scripts/chapters/ch5/*`, tests `game/tests/test_ch4*.gd`, `game/tests/test_ch5*.gd`, optional `game/tests/support/ch4_sim.gd` / `ch5_sim.gd`.

Build (docs/02 "Chapter 4" and "Chapter 5"), replacing the placeholder build.gd files:
- **Chapter 4 · Notebook Nights, 2–3 rooms.** Clicky Pen (Wren): one click toggles every orange-inked object nearby between solid and see-through. Desk Lamp (Ollie): a beam he aims (facing); objects in the beam cast a solid shadow platform on the paper wall/floor (gray-box: a projected box collider). Rooms: shadow stairs (he shines through a row of pencils so their shadows form steps for her), light gate (inked wall blocks the beam; she clicks it see-through so light passes, then solid at the right moment to drop a shadow bridge), optional rhythm crossing.
- **Chapter 5 · The Unfinished, 2–3 rooms with the swap.** Pencil (first Wren): trace a blue construction line and it becomes a solid sketch for a few seconds, then fades. Ink (first Ollie): ink a penciled object while it's there and it becomes permanent; ink is limited (a counter). Halfway, a swap zone trades the tools (Wren gets Ink, Ollie gets Pencil) and the HUD reflects it. Include one room where the Blank (a white wall) advances and erases what's behind, so they must sketch and ink ahead.
- Each chapter: start-to-goal playthrough test with simulated input only, plus a "one player alone can't" test. Unit-test tool rules (toggle, ink count, pencil lifetime, swap).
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
