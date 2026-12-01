# Piece hud: HUD state, camera fade, playtest log (Done means 3, 4, 5)
Worktree /Users/hwiii/Github/margins-wt/hud, branch gp/hud. Godot 4.7.2 is on PATH as `godot`. Timezone America/New_York; English.
Read first: this file, /Users/hwiii/Github/margins/plans/261201-1712-playtest-ready-ux/plan.md (the contract), docs/08-prototype.md (how the game works) and the code you build on.

Rules for every piece:
- Work only in your worktree (cd there first). Edit only the files you own; if you need a change elsewhere, say so in your report instead.
- **Headless only:** never launch a windowed Godot (nothing without --headless; tools/run-online-test.sh is fine). The user is using this screen.
- Root causes in shared code, not per call site. No new dependencies or downloaded assets. Gray-box quality: simple, readable, gamepad first.
- Every behaviour you add gets a test that fails without it (check by reverting once). Simulated input via Input.action_press/release, as the existing sims do.
- Commit often. The full suite (tools/run-godot-tests.sh) must pass before your final commit. Never push, merge or rebase.
- Write notes to /Users/hwiii/Github/margins/plans/261201-1712-playtest-ready-ux/reports/<piece>.md: what changed, the decisions you made, and anything left over.
- Hard stop for new work: 19:30 ET. Then commit what passes, write your notes, and perch report ending with Status: DONE | DONE_WITH_CONCERNS | BLOCKED, plus a one or two sentence Summary.

Deliver Done means 3, 4 and 5 in plan.md.
- **HUD (hud.gd):** each corner adds "DOWNED · revive 40%", "carrying", "holding" style state next to the tool text. The online client reads the mirrored player state; if net_get/net_set lack a field, add it in player.gd (small hunk, see plan.md).
- **Camera fade:** follow_camera.gd already pulls the camera in when a wall is in the way (`_arm_reach`). When the reach drops under about 1.2 m, fade that camera's own character on that player's viewport only. Materials may be shared between players and viewports (Looks.toon), so don't change a shared material for everyone. Find a per-viewport way (for example render layers per viewport, or per-instance overrides) and prove in a test that the other viewport is unaffected.
- **Playtest log (new scripts/core/playtest_log.gd):** bind to the level (one line next to hud.bind in main.gd, see plan.md). Record per-room time between checkpoints, respawns, falls (a respawn from falling, as opposed to both being downed), downs, revives, pings and each player's idle time (no movement input). Write `user://playtest/<timestamp>-<id>.json` on completion, restart, quit and disconnect: hook level teardown so every exit path flushes once. Don't count paused time (pause is being built in parallel; treat level.process_mode DISABLED as paused). Host only when online. Test that the file is written, read it back and check the numbers.