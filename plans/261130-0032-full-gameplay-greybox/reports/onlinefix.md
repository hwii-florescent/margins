# Piece O · Online fixes after review (I1, I2, I3, N3, N4)

Branch gp/onlinefix (from feat/full-gameplay-greybox 4d9c6b4). All five findings are fixed in shared code. The suite passes (43 test files, 0 failed), and `tools/run-online-test.sh` passes: all 9 registry entries mirror, and Chapter 1 completes online in 79.7 s with 0 respawns.

## What changed

**I1 and N4: look controls online.** `FollowCamera.controls` decides whose local controls turn a camera:
- `"own"`: the couch behaviour. The camera takes its own player's look keys and pad stick, plus the mouse when it follows a keyboard Wren.
- `"all"`: an online client's Ollie. It takes every local look control (Z/C/T/G, [ ] P L, any pad's right stick) and the mouse.
- `"none"`: the remote player's camera. It takes no local input, because its angles arrive over the network.

`main._set_state` sets the mode on every state change, from `net.mode` and `_is_remote`, so connecting, disconnecting and leaving can't leave a stale mode behind. On the client, Wren's camera is `"none"` and now follows the host's Wren angles, which travel in the snapshot's `main.cam` (validated by `Snapshot.apply_camera`). On the host, Ollie's camera is `"none"`, so the host's local p2 keys and a pad on slot p2 can no longer fight the angle the client sends.

**I2: Esc and the back button.**
- `main._input` handles the Esc press that frees a captured mouse, and consumes it, so that press reaches no menu.
- Every back or leave action now goes through `main._is_back`: Esc, or the pad's Back (Select / View) button. It no longer goes through `ui_cancel`.
- Every panel names the button ("Esc / pad Back: …"). The client's join and results panels now also say "Esc / pad Back: leave the online game".

Mouse capture state is kept in `FollowCamera.mouse_captured`, because headless Godot doesn't report `Input.mouse_mode` back.

Finding: in Godot 4.7.2, `ui_cancel` holds only Escape and no pad button. So pad B (dash) never actually left the game. The real pad gap was that a pad player couldn't go back or leave at all, even though the panels said "Esc / B". Pad Back fixes that. B stays a gameplay-only button, and a test guards it.

**I3: snapshot size.** The host still sends full state every physics tick (60 Hz, unreliable_ordered), now deflated (`Snapshot.pack` / `Snapshot.unpack`, a PackedByteArray RPC):
- Full state is mostly identity bases, zeros and repeated keys, so it shrinks about 5×.
- One lost packet still loses only one tick. There is no delta state to resync.
- `unpack` caps inflation at 1 MiB and never decodes objects.

`Snapshot.PACKET_BUDGET` is 1100 bytes for the payload. That leaves about 100 bytes for the RPC and ENet headers inside the 1200-byte target. The online check fails if any chapter's packet on the join screen, or the largest packet during Chapter 1 play, goes over the budget.

**N3: client duel scores.** `tictactoe_board.net_set` and `hopscotch_course.net_set` call `Scoreboard.finish` once, when a mirrored duel goes from open to over. A client that joins after the duel ended saves nothing.

## Snapshot sizes (bytes)

| Chapter | Before (raw) | Packet at start | Largest packet in play |
|---|---|---|---|
| prologue | 2488 | 538 | 637 |
| ch1 | 5528 | 833 | 1076 (online run), 1056 (sim) |
| ch2 | 4900 | 933 | 1075 |
| ch3 | 2976 | 661 | 804 |
| ch4 | 3168 | 666 | 777 |
| ch5 | 3068 | 577 | 637 |
| ch6 | 2336 | 529 | 597 |
| duel_tictactoe | 1848 | 475 | 543 |
| duel_hopscotch | 1752 | 419 | 499 |

How each column was measured:
- **Before** and **at start**: `test_every_chapter_snapshot_fits_one_fragment` in test_net_snapshot.gd, using the real `main._snapshot()`. The online run's join-screen numbers match within 3 bytes.
- **Largest packet in play**: every chapter's playthrough sim (prologue, chapter_playthrough, rocket, boss, ch2 to ch6, both duels), run through a scratch runner that packs every third tick. For Chapter 1, the two-process online run also reports its largest packet. The sims build levels without `main`, so the sim numbers leave out a few bytes of main state.

## Tests (each fails with its fix reverted; checked by reverting each one)

- test_net_snapshot.gd:
  - `test_client_look_controls_turn_only_ollies_camera` (I1): Z, the mouse and P turn Ollie's camera, never Wren's; those angles go to the host; Wren's view follows the host.
  - `test_host_ignores_local_look_controls_for_ollie` (N4).
  - `test_client_leaves_only_on_back_never_on_dash_or_the_mouse_escape` (I2).
  - `test_every_chapter_snapshot_fits_one_fragment` (I3: budget and round trip).
  - `test_online_client_saves_the_duel_result_once` (N3: once, not on late join, both duels).
- test_main_flow.gd:
  - `test_escape_that_frees_the_mouse_does_nothing_else`: results stay up.
  - `test_pad_b_is_dash_and_never_skips_the_results`: pad Back goes back.
- online_check.gd: packet budget per chapter and during Chapter 1 play.

## Known gaps and notes for the lead

- During play there is still no way to leave online (no pause menu). Leaving works from every menu: connecting, select, join and results on the client; select on the host.
- The ch1 and ch2 peaks (about 1075 bytes) are within about 25 bytes of the budget. If a chapter grows past it, the next step is to send only changed nodes, refreshing the rest round-robin. The `ponytail:` comment in main.gd says so.
- On one machine (localhost), host and client share user://scoreboard.json, so a duel won there counts twice. On two machines each counts once.
- Stale text outside my files: docs/08-prototype.md and reports/online.md still say "Esc / B" for back and leave. It is now "Esc / pad Back".
