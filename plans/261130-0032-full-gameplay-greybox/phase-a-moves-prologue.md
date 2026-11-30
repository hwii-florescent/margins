# Piece A · Shared moves + Prologue
Worktree `/Users/hwiii/Github/margins-wt/moves`, branch `gp/moves`.

You own: `game/scripts/game/player.gd`, `game/scripts/core/input_setup.gd`, new `game/scripts/game/moves/*`, `game/scripts/render/ping_marker.gd`, `game/scripts/chapters/prologue/*`, tests `game/tests/test_moves_*.gd`, `game/tests/test_prologue*.gd`, and `game/tests/test_input_setup.gd`.

Build (docs/02-gameplay.md "Shared moveset" and "Prologue"):
1. Input: add dash, grab, ping actions with keyboard fallbacks that don't clash (P1 WASD/Space/E side, P2 arrows/RShift// side) and pad bindings B = dash, X = grab, RB = ping. RT alone is the tool now (remove RB from tool).
2. Dash: short burst along facing, with a cooldown; must not let one player clear a 10 m gap alone (keep test_solo_bypass_sim passing; extend it with dash).
3. Grab / carry / throw: pick up a "carriable" body (group "carriable") in front, carry it above the head, throw it. Heavy objects (group "heavy") only move when both players grab them and walk the same way.
4. Revive: when a player is `downed` (knock_down()), the partner standing within ~1.5 m holding grab for 2 s revives them; show a progress ring. Both downed = both respawn at the checkpoint. Lava still respawns as before.
5. Ping: RB drops a marker at the aimed point/target that shows on both screens for ~3 s (one per player).
6. Prologue, the Attic (hands only, 3 rooms): carry a heavy trunk together to a gap/ledge; one holds the ladder (stands at its base holding grab) while the other climbs; one holds the flashlight (carriable lamp that lights a dark area so a hidden path/switch becomes visible/solid) while the other crosses. Goal = both at the attic window.
7. Tests: each move with simulated input (dash distance + cooldown, carry/throw, heavy needs both, revive timing, ping lifetime), the Prologue playthrough start to goal, and "one player alone can't move the trunk / climb without the ladder held".
Keep every existing test passing (Chapter 1 behavior must not change except RB).

## Rules for every piece
- Work only in your worktree; first `cd` there. Godot 4.7.2 is on PATH as `godot`. Read plan.md (the contract) first, then the existing code you build on.
- Gray-box quality: simple meshes from Looks/Palette, readable ▲/● cues, levels as data. Gameplay over polish.
- Every co-op challenge must be impossible alone; prove at least one per chapter in a test.
- Commit early and often on your branch. Full test suite must pass before your final commit.
- Hard stop for new work: **03:15 ET**. Then commit what passes, write your notes file, and `perch report`.
- Out of scope: final art, audio, story, bosses/set pieces for Chapters 2–6, double jump, manual aim, online (except piece F).
- Never push, merge, rebase other branches, or edit files another piece owns. If you need a change in someone else's file, say so in your report instead.
- Stop and report blocked only for a failure you can't explain after real diagnosis.
