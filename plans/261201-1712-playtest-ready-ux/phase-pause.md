# Piece pause: pause menu (Done means 1, closes #4)
Worktree /Users/hwiii/Github/margins-wt/pause, branch gp/pause. Godot 4.7.2 is on PATH as `godot`. Timezone America/New_York; English.
Read first: this file, /Users/hwiii/Github/margins/plans/261201-1712-playtest-ready-ux/plan.md (the contract), docs/08-prototype.md (how the game works) and the code you build on.

Rules for every piece:
- Work only in your worktree (cd there first). Edit only the files you own; if you need a change elsewhere, say so in your report instead.
- **Headless only:** never launch a windowed Godot (nothing without --headless; tools/run-online-test.sh is fine). The user is using this screen.
- Root causes in shared code, not per call site. No new dependencies or downloaded assets. Gray-box quality: simple, readable, gamepad first.
- Every behaviour you add gets a test that fails without it (check by reverting once). Simulated input via Input.action_press/release, as the existing sims do.
- Commit often. The full suite (tools/run-godot-tests.sh) must pass before your final commit. Never push, merge or rebase.
- Write notes to /Users/hwiii/Github/margins/plans/261201-1712-playtest-ready-ux/reports/<piece>.md: what changed, the decisions you made, and anything left over.
- Hard stop for new work: 19:30 ET. Then commit what passes, write your notes, and perch report ending with Status: DONE | DONE_WITH_CONCERNS | BLOCKED, plus a one or two sentence Summary.

Deliver Done means 1 in plan.md. The flow lives in main.gd (`_set_state`, `_input`, `_unhandled_input`, `_apply_running`); back and leave go through `main._is_back` (Esc or pad Back, never B, which is dash). Remember that the first Esc while the mouse is captured only frees the mouse (main._input), and that the client never simulates (net.mode == "client"). Reuse hud.show_panel for the panel text if it is enough; if you need a real menu control in hud.gd, say so in your report instead of editing hud.gd. "Restart from checkpoint" respawns both players at the current checkpoint and resets the room the way a both-downed respawn does. Make sure the existing test_main_flow and online tests still pass, and that tools/run-online-test.sh passes.