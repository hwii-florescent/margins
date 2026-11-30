# Piece B · Finish Chapter 1
Worktree `/Users/hwiii/Github/margins-wt/ch1`, branch `gp/ch1`.

You own: `game/scripts/level/level_data.gd`, the Chapter 1 parts of `game/scripts/level/level_builder.gd` (helper signatures are frozen), `game/scripts/game/` drawing files (drawing.gd, caterpillar, bird, cloud, flower, crayon/kazoo tools, zone.gd, game_state.gd) plus new Chapter 1 entities, `game/scripts/chapters/ch1/*` (new, if you want it), `game/scripts/render/cue_markers.gd`, `game/tests/support/sim.gd`, the room/playthrough tests, and only the function `test_finishing_through_the_goal_zone` in `game/tests/test_main_flow.gd`.

Build after the current room 4 (docs/02 "Chapter 1"):
1. Lamp drawing: Wren colors it, Ollie wakes it to shine (a light + glow), freeze keeps it shining.
2. Room 5 · Protect: Erasers (small enemies, blue-gray rubber blocks) wander toward players and knock them down on touch (`player.knock_down()`). Wren colors a bridge/caterpillar while Ollie wakes a bird that carries Erasers away (or a lamp that scares them). Neither can finish alone.
3. Set piece · crayon rocket: both board a rocket that flies a fixed path through rings; Wren colors missing rocket parts (fins, nose) mid-flight before each ring, Ollie wakes the booster at each ring. Missing a ring = retry from the set piece checkpoint, no game over.
4. Boss · the Scribble Beast (afraid of the dark) in an arena: Wren colors lamps around it, Ollie wakes them to shine; the beast knocks lamps over (fades them) on a timer; with N lamps lit at once it calms; then a giant nightlight finale needs both (color + wake). Calmed beast = chapter goal opens.
5. Update sim.gd with routines for the new rooms, and extend test_chapter_playthrough_sim so a simulated-input run goes start → boss calmed → goal. Keep "nobody crosses alone" tests valid and add one for the Protect room and the boss.
6. Online contract: put drawings and new moving/stateful entities in group "net_sync" and give drawing.gd `net_get()`/`net_set(d)` (state + motion progress) so a client can mirror them.
Downed players: piece A builds the partner revive; your tests may call `player.revive()` directly where needed.

## Rules for every piece
- Work only in your worktree; first `cd` there. Godot 4.7.2 is on PATH as `godot`. Read plan.md (the contract) first, then the existing code you build on.
- Gray-box quality: simple meshes from Looks/Palette, readable ▲/● cues, levels as data. Gameplay over polish.
- Every co-op challenge must be impossible alone; prove at least one per chapter in a test.
- Commit early and often on your branch. Full test suite must pass before your final commit.
- Hard stop for new work: **03:15 ET**. Then commit what passes, write your notes file, and `perch report`.
- Out of scope: final art, audio, story, bosses/set pieces for Chapters 2–6, double jump, manual aim, online (except piece F).
- Never push, merge, rebase other branches, or edit files another piece owns. If you need a change in someone else's file, say so in your report instead.
- Stop and report blocked only for a failure you can't explain after real diagnosis.
