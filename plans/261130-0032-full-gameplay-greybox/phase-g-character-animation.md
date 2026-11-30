# Piece G · Character animation
Worktree `/Users/hwiii/Github/margins-wt/anim`, branch `gp/anim`.

You own: the visual parts of `game/scripts/game/player.gd` (`_build_visual` and helpers; you may add read-only state getters such as `is_dashing()` / `is_gliding()` if missing), new `game/scripts/render/character_animator.gd`, tests `game/tests/test_character_animator.gd`. Do NOT change movement/physics lines in player.gd (piece H changes the movement basis there).

Build procedural animation for the gray-box Wren and Ollie (no rigs or imported assets):
1. Give both figures simple arms (and hands) so poses read. Keep their silhouettes (Wren triangle body + pointy bangs, Ollie round body + curly hair).
2. An animator node under each player that picks a state each tick and poses the parts: idle (breathing bob), walk/run (leg + arm swing and body bob scaled by speed), jump (squash on takeoff, stretch rising), fall, glide (arms out, gentle sway), land (short squash), dash (lean + stretch + a few crayon speed streaks), carry (arms up holding), climb (alternating arms/legs on the ladder), downed (lying flat, faded), being revived.
3. Match the art direction (docs/03): poses update in steps (about 12 per second, "on twos"), squash-and-stretch, nothing smooth-tweened that fights the crayon look.
4. It must also work on an online client where the simulation is off: derive speed and air time from the change in global position when the player isn't simulating, and read state flags (downed, carrying, dashing, gliding, climbing) from the player. Add any flag the client needs to the player's `net_get()`/`net_set()` (they already exist).
5. Tests driven by simulated input: the animator reports the right state for standing, walking, jumping, gliding, dashing, carrying and downed, and the leg pose actually changes over time while walking.
Keep every existing test passing.

## Rules for every piece
- Work only in your worktree; first `cd` there. Godot 4.7.2 is on PATH as `godot`. Read plan.md (the contract) first, then the existing code you build on.
- Gray-box quality: simple meshes from Looks/Palette, readable ▲/● cues, levels as data. Gameplay over polish.
- Every co-op challenge must be impossible alone; prove at least one per chapter in a test.
- Commit early and often on your branch. Full test suite must pass before your final commit.
- Hard stop for new work: **03:15 ET**. Then commit what passes, write your notes file, and `perch report`.
- Out of scope: final art, audio, story, bosses/set pieces for Chapters 2–6, double jump, manual aim, online (except piece F).
- Never push, merge, rebase other branches, or edit files another piece owns. If you need a change in someone else's file, say so in your report instead.
- Stop and report blocked only for a failure you can't explain after real diagnosis.
