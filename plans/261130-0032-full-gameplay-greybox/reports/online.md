# Piece F · LAN online co-op

Two machines on the same network can now play any chapter together. The host plays Wren and runs the game; the other machine joins as Ollie and mirrors it. `tools/run-online-test.sh` proves it with two headless Godot processes on localhost: all 9 registry ids load and mirror on the client with no missing nodes, then Chapter 1 is played start to goal with each machine driving only its own player. The host completes it, the client shows "complete", and when the host leaves the client returns to the title with a message.

Results on gp/online: the online test passes (Chapter 1 in 39.6 s of play, 0 respawns) and the suite is 18 passed, 0 failed. In a scratch merge of gp/online onto feat/full-gameplay-greybox (with moves, the full Chapter 1, Chapters 2 to 6, duels, animation and orbit cameras), the online test passes on the full Chapter 1 (rocket and boss included, 79.7 s, 0 respawns) and the suite is 38 passed, 0 failed. The merge was clean.

## How to play online

1. On the title, choose with Up / Down (D-pad or arrows) and START (or Enter):
   - **Play on this couch** is the default and works as before.
   - **Host a LAN game**: you are Wren. The panel shows your address and port 24565 and waits for Ollie. Esc / B cancels.
   - **Join a LAN game**: you are Ollie. Type the host's address (digits, dots, Backspace) or change its last number with Left / Right on a gamepad. It starts as 127.0.0.1. START connects, Esc / B goes back.
2. When Ollie connects, the host picks the chapter. Ollie sees which one is selected.
3. On the join screen, each player presses A (or Space) on their own machine. The host presses START once both are ready.
4. Results show on both machines. The host chooses to replay (START) or pick another chapter (Esc / B). On the client, Esc / B leaves the game from any menu.
5. If either side disconnects, both return to the title with a message ("Ollie disconnected" or "The host disconnected").

Ollie's machine accepts every local control as Ollie: WASD/Space/E, the arrows/Right Shift//, and any gamepad. A gamepad joins on the local Ollie slot, so its look stick turns Ollie's orbit camera. The split-screen layout is the same on both machines. Online is hidden in the web build, because browsers have no ENet.

## How it works (game/scripts/net)

- `net_session.gd` is the ENet transport (port 24565, one client) and its RPCs: level to load, a snapshot every physics tick, client input, the client's join, and one-off effects (the kazoo note).
- `snapshot.gd` holds the pure data functions, unit-tested in `test_net_snapshot.gd`:
  - Players: transform, visual yaw, facing, on-floor, what they stand on, the tool's HUD text, and `net_get`/`net_set` when the player has them. Animation flags added there sync automatically.
  - Everything in group `net_sync` (plus the Chapter 1 drawings and flowers through a duck-typed fallback): global transform, visibility, and `net_get`/`net_set` when present.
  - game_state (checkpoint, respawns, elapsed, completed) and `result_text`.
- Input: the client sends its action strengths (move axes, jump, tool, dash, grab, ping; missing actions are skipped) plus Ollie's `camera_yaw`/`camera_pitch` whenever they change. The host queues them and applies one state per tick to p2, so short taps survive. Local p2 devices on the host are overridden while online. The camera angles go to Ollie's FollowCamera on the host, because it rewrites the player's `camera_yaw` every frame.
- The client builds the same chapter by id. `Snapshot.make_mirror` disables its simulation, turns off `sync_to_physics` on moving bodies so they take mirrored transforms, and keeps particles and cue markers animating. The host's main state (select index, joined, playing or complete) drives the client's screens. Snapshots carry a level serial, so stale ones are dropped.
- Host input from the network is validated: unknown actions and non-numbers are ignored, strengths and angles are clamped, and the chapter id must be in the registry.

## Tuning

| What | Value | Where |
|---|---|---|
| Port | 24565 (UDP) | net_session.gd |
| Snapshot rate | every physics tick (60 Hz), full state, unreliable ordered | main.gd |
| Client input | sent on change, reliable | main.gd |
| Host input backlog | one state per tick; beyond 8 queued, skips ahead | main.gd |

## Partial or known gaps

- Snapshots are full state every tick with no delta compression or interpolation. That is fine on a LAN, but a big chapter costs a few KB per tick. The upgrade path is noted in a `ponytail:` comment.
- Only nodes the builder created can be mirrored. Nodes spawned at runtime (projectiles, for example) don't appear on the client unless something already in `net_sync` shows them.
- The client's tool aim ring is computed locally from mirrored positions, so it can be a tick behind the host.
- During play, a gamepad that disconnects on the client isn't re-claimed. A host pad that disconnects still pauses for Wren as before.
- The web smoke test (`tests/e2e/web-smoke.test.cjs`) wasn't run here. The web export built, but the Playwright library isn't installed on this machine. The web title text and flow are unchanged, since online is hidden there.
- `main.gd`'s screenshot tour still stops at room 4 of the old Chapter 1 (piece B noted this).

## Cross-piece notes

- ch4's lamp tool node had no name, so its auto name differed between builds and its `LampBeam` couldn't be matched. `Snapshot.stable_names` now names any unnamed player tool "Tool" on both sides. A cleaner fix would be for `level_builder.add_players` to set `player.tool.name = "Tool"` (piece B's file).
