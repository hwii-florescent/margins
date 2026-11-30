# Piece F · LAN online co-op
Worktree `/Users/hwiii/Github/margins-wt/online`, branch `gp/online`.

You own: `game/scripts/main.gd`, `game/scripts/ui/hud.gd`, new `game/scripts/net/*`, `tools/run-online-test.sh` (new), tests `game/tests/test_net*.gd` (keep `game/tests/test_main_flow.gd` passing; only piece B may edit its goal-zone test), `tests/e2e/web-smoke.test.cjs`.

Build with Godot's high-level multiplayer (ENetMultiplayerPeer), port 24565:
1. Menu: on the title or chapter select, the player can choose Host or Join (type an IP, default 127.0.0.1). Keyboard and gamepad usable. Local couch play stays the default and unchanged.
2. Host-authoritative: the host plays Wren (p1) and runs the simulation; the client plays Ollie (p2). The client sends its action state (`p2_*`: move axes, jump, tool, and dash/grab/ping once piece A adds them — treat unknown actions gracefully) every physics tick; the host applies them with `Input.action_press/release` (or strength) for p2, ignoring local p2 devices while online.
3. The client builds the same chapter (host tells it which id), disables its own simulation, and mirrors snapshots: both players (transform, visual yaw, downed), every node in group "net_sync" (global transform, visible, plus net_get/net_set when present), game_state (checkpoint, respawns, elapsed, completed), and main state (playing/complete). Same split-screen layout on both machines.
4. Chapter select and join flow work online (host picks), results show on both, disconnect returns both to the title with a message.
5. Ch1 drawings get net_get/net_set from piece B; until then, a duck-typed fallback in scripts/net for nodes with `state` (DrawingState) and `motion` is fine.
6. Tests: unit tests for snapshot encode/apply and input packing; `tools/run-online-test.sh` starts two headless Godot processes on localhost (host + client), the client drives p2's inputs and the host drives p1's, and Chapter 1 completes on the host while the client sees "complete". Also check every registry id loads on the client. Exit code 0 only when all pass.

## Rules for every piece
- Work only in your worktree; first `cd` there. Godot 4.7.2 is on PATH as `godot`. Read plan.md (the contract) first, then the existing code you build on.
- Gray-box quality: simple meshes from Looks/Palette, readable ▲/● cues, levels as data. Gameplay over polish.
- Every co-op challenge must be impossible alone; prove at least one per chapter in a test.
- Commit early and often on your branch. Full test suite must pass before your final commit.
- Hard stop for new work: **03:15 ET**. Then commit what passes, write your notes file, and `perch report`.
- Out of scope: final art, audio, story, bosses/set pieces for Chapters 2–6, double jump, manual aim, online (except piece F).
- Never push, merge, rebase other branches, or edit files another piece owns. If you need a change in someone else's file, say so in your report instead.
- Stop and report blocked only for a failure you can't explain after real diagnosis.
