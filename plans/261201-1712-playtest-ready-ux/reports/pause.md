# Piece pause: pause menu (Done means 1, closes #4)

Branch `gp/pause` in /Users/hwiii/Github/margins-wt/pause. Commits: 0bdd428 (feature and tests), then the online-check and test-hardening commits after it.

## What changed
- **game/scripts/main.gd**
  - New main state `paused`, between `playing` and the menus. `_apply_running` already runs the level only in `playing`, so pausing disables the level node. The game clock, players, drawings and physics callbacks all stop.
  - `_pause_input(event)` is called first in `_unhandled_input` while playing or paused, on the host, the client and offline.
    - In play, START (any pad, or Enter) or Esc / pad Back pauses.
    - While paused, a pad's START or Esc / pad Back resumes, and A or Enter picks the highlighted option.
    - The Esc that only frees a captured mouse is still handled by `_input`, so it never reaches this code.
  - Up and Down are polled in `_process` with `Input.is_action_just_pressed("ui_up"/"ui_down")`. These actions cover the arrow keys, the d-pad and the left stick on any pad. Polling means a held stick moves the highlight once per push, not once per motion event.
  - `_pause_command(cmd)` is the single place commands run: pause, resume, up, down, restart, quit.
    - On the client, every command goes to the host through `net.send_pause`, except quit, which leaves the online game (`_leave_online("")`).
    - The host only accepts `REMOTE_PAUSE` (pause, resume, up, down, restart) from the network. A client can't send the host to chapter select.
  - Restart from checkpoint (`_restart_from_checkpoint`) runs these steps for each player: throw(0.0), then game_state.respawn, then revive. That is what a both-downed respawn does (player.knock_down), so respawns goes up by 2. After the restart, play resumes.
  - Quit sets state `select`. Online, the host's snapshot then takes the client to its "host is choosing" screen.
  - Pausing frees the mouse, so the next Esc resumes play instead of only freeing the mouse. Paused cameras get `controls = "none"`: they don't turn, and a click doesn't capture the mouse.
  - Snapshots carry `main.pause` (the highlight). The client clamps it and accepts `paused` as a host state. The client's pause panel says "Leave the online game" for the third option.
- **game/scripts/net/net_session.gd**: new client→host reliable RPC `_pause(command)`, with `send_pause()` and the signal `pause_requested`.
- **game/scripts/net/online_check.gd** (run by tools/run-online-test.sh) plays the pause menu between two real processes:
  1. Ollie pauses with Esc on the client.
  2. The host checks that its clock stands still.
  3. Ollie picks Restart with Down then A, and the host checks that respawns went up by 2.
  4. Wren pauses with a pad's START, and Ollie resumes with pad Back.
  5. After the results, the host plays again, pauses and picks Quit. Both machines must reach chapter select.
  6. Then the host leaves, as before.
- **game/tests/test_pause.gd** (new, 14 tests):
  - Offline: every option, each pause and resume button, the mouse Esc, the frozen clock and position, and the highlight moved by arrows, d-pad and stick.
  - Online without a socket: the host obeys the client's commands and rejects quit and unknown commands, the host's Quit, the client mirroring the panel, the client sending every command (through a recording FakeNet), and the client's Quit leaving.

## Verification
- tools/run-godot-tests.sh: 53 files passed, 0 failed. The self-check is OK.
- tools/run-online-test.sh: ONLINE TEST PASS. The largest snapshot during play was 1088 bytes.
- Revert check: with main.gd and net_session.gd put back to the base commit, test_pause failed 13 of 14 tests. The one that still passed is `test_no_pause_outside_play`, a regression guard.

## Decisions
- I used a real state, `paused`, instead of a flag. The existing host-state mirroring and the release of Ollie's input when leaving `playing` then work with no extra code. It also makes the web smoke test print `MARGINS_STATE paused`.
- In play, Enter (the keyboard's START) also pauses. While paused, Enter confirms and Esc resumes, because Enter can't do both.
- For other pieces: `level.process_mode == PROCESS_MODE_DISABLED` (or `main.state == "paused"`) is the signal that play is paused. The game clock (game_state.elapsed) doesn't advance while paused.
- The panel text goes through hud.show_panel. I didn't edit hud.gd and don't need a real menu control.

## Left over
- tools/run-online-test.sh's header comment doesn't mention the pause round. I don't own that file. A suggested line: "…and plays the pause menu (client pause, restart, resume; host quit to chapter select)".
- The title and chapter-select menus still read ui_up/ui_down from events. A held stick may skip there. Moving them to the same polling would be a small follow-up in main.gd, but it is outside Done means 1.
- Docs (docs/08, README) need a line on the pause controls. The orchestrator owns them.
