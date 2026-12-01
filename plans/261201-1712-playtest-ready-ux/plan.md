# Playtest-ready UX pass
Issue #5. Integration branch `feat/playtest-ready` (from main bef6176). Pieces work in worktrees under /Users/hwiii/Github/margins-wt/ and never push or merge; the orchestrator merges.

**Done means**
1. **Pause menu (closes #4).**
   - During play, Start on any pad or Esc on the keyboard opens a pause panel for both players. An Esc that only frees a captured mouse doesn't count.
   - The panel offers Resume, Restart from checkpoint and Quit to chapter select. Either player navigates it with a stick, the d-pad or the arrow keys, and confirms with A or Enter. Start, Esc or pad Back resumes.
   - The simulation freezes while paused.
   - Online, either player can pause: the host's simulation pauses and both machines show the panel. Quit on the client leaves the online game; on the host it returns both to chapter select.
   - Simulated-input tests cover every option, offline and online.
2. **Placeholder sound.**
   - Short sounds are generated in code (no downloaded or binary audio assets) for: jump, dash, landing, tool use, a success cue (a drawing or gadget wakes, a gate opens, a bell rings and the like), checkpoint, downed, revive complete, respawn, ping and chapter complete.
   - Nothing clips when several play at once.
   - The sounds play on the online client too and work in the web build.
   - Tests prove each event triggers its sound, offline and on an online client.
3. **HUD state.** Each player's corner shows when they are downed (with revive progress), carrying something or holding a heavy object. This also works on the online client. Tested.
4. **Camera fade.** When a wall pushes a camera within about 1.2 m of its character, that character fades out on that player's screen only and comes back when the camera pulls away. The other screen is unaffected. Tested.
5. **Playtest log.**
   - Every chapter or duel played writes `user://playtest/<timestamp>-<id>.json`.
   - It holds per-room (checkpoint to checkpoint) time, respawns, falls, downs, revives, pings and each player's idle time.
   - It is written on completion, restart, quit and disconnect.
   - docs/08 says where to find it on macOS and the web.
   - A test reads the file back.
6. **Verification and shipping.**
   - All tests and the self-check pass. The online test, both exports and the web smoke test pass.
   - Docs are updated.
   - An isolated review is clean, the PR is merged, and this issue is labelled `shipped`.

**Out of scope:** final audio and music, a settings or volume menu, gameplay retuning, new mechanics, and the Chapter 2–6 bosses.

## Pieces and file ownership
| Piece | Delivers | Owns |
|---|---|---|
| pause | Done means 1 | game/scripts/main.gd (except the two hook spots below), game/scripts/core/input_setup.gd, game/scripts/net/*, tests: test_main_flow.gd, test_net_*.gd, new test_pause*.gd |
| sound | Done means 2 | new game/scripts/audio/*, game/scripts/game/player.gd (new signals and their emit calls only), tests: new test_sfx*.gd |
| hud | Done means 3, 4, 5 | game/scripts/ui/hud.gd, game/scripts/render/follow_camera.gd, game/scripts/render/character_animator.gd, new game/scripts/core/playtest_log.gd, tests: new test_hud*.gd, test_camera*.gd, test_playtest_log.gd |

## Shared spots (keep edits small and self-contained; the orchestrator resolves overlaps)
- **Level hook in main.gd:** where main.gd calls `hud.bind(level)`, sound and hud may each add one line that binds their node to the new level. pause must not move or restructure that spot.
- **Online events:** the client hears one-off effects through `net_session.event_received` (see how main.gd forwards the kazoo note). sound may add one small forwarding hook for its events in main.gd. pause keeps that path working.
- **player.gd:** sound adds signals (jumped, dashed, landed, …) and their emits. hud may add fields to `net_get`/`net_set` if the client needs more mirrored state (carrying, holding heavy, revive progress). Both keep their hunks small.
- **Pausing:** pause freezes the level; sound and the playtest log must not count paused time (idle time and room time) and should not play sounds while paused.
- **Docs:** the orchestrator updates docs/08 and README from your notes. Don't edit docs.
