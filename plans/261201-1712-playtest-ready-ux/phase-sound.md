# Piece sound: placeholder sound (Done means 2)
Worktree /Users/hwiii/Github/margins-wt/sound, branch gp/sound. Godot 4.7.2 is on PATH as `godot`. Timezone America/New_York; English.
Read first: this file, /Users/hwiii/Github/margins/plans/261201-1712-playtest-ready-ux/plan.md (the contract), docs/08-prototype.md (how the game works) and the code you build on.

Rules for every piece:
- Work only in your worktree (cd there first). Edit only the files you own; if you need a change elsewhere, say so in your report instead.
- **Headless only:** never launch a windowed Godot (nothing without --headless; tools/run-online-test.sh is fine). The user is using this screen.
- Root causes in shared code, not per call site. No new dependencies or downloaded assets. Gray-box quality: simple, readable, gamepad first.
- Every behaviour you add gets a test that fails without it (check by reverting once). Simulated input via Input.action_press/release, as the existing sims do.
- Commit often. The full suite (tools/run-godot-tests.sh) must pass before your final commit. Never push, merge or rebase.
- Write notes to /Users/hwiii/Github/margins/plans/261201-1712-playtest-ready-ux/reports/<piece>.md: what changed, the decisions you made, and anything left over.
- Hard stop for new work: 19:30 ET. Then commit what passes, write your notes, and perch report ending with Status: DONE | DONE_WITH_CONCERNS | BLOCKED, plus a one or two sentence Summary.

Deliver Done means 2 in plan.md. Generate every sound in code (for example AudioStreamWAV built from samples, or AudioStreamGenerator): short, distinct, friendly paper and crayon blips, pitched per player so Wren and Ollie can be told apart. One small Sfx node that binds to a level and listens to existing signals (player.tool_used, player.downed_changed, game_state.respawned / checkpoint_reached / chapter_completed, drawing.state_changed and the chapter gadget signals) plus new player signals you add (jumped, dashed, landed). Use a handful of pooled players or a polyphony limit, and a limiter or headroom, so nothing clips. Online: the client doesn't simulate, so the host must forward sound events through the existing net event path (one small hook in main.gd, see plan.md) and the client plays them. No sounds while the level is paused. Tests can count requested plays (for example an Sfx.played log) rather than listen to audio. Check that the web export still builds (tools/export-builds.sh) and say in your notes whether anything differs on the web.