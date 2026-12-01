# Sound piece: placeholder sound (Done means 2)

Branch `gp/sound`, worktree /Users/hwiii/Github/margins-wt/sound.

## What changed
- **New `game/scripts/audio/sfx.gd` (Sfx node).** Every sound is generated in code as a 16-bit mono `AudioStreamWAV` (22 050 Hz): a short note list per sound, a triangle wave for Wren a major third up (×1.26), a sine for Ollie a minor third down (×0.84), shared cues at written pitch, and a little filtered noise for a crayon scratch. Streams are built on first use and cached.
  - Sounds: jump, dash, land, tool, ping, downed, revive (complete), respawn (all per player), and success, checkpoint, complete (shared).
  - `bind(level)` listens to: the new player signals `jumped`, `dashed`, `landed`, `pinged`, plus `tool_used`, `downed_changed` (true = downed, false = revive complete), `game_state.respawned / checkpoint_reached / chapter_completed`, a drawing's `state_changed` when it turns AWAKE, a ch6 paint shape's `state_changed` when it becomes painted, and the gadget signals `rang, pressed, sunk, was_cut, stroke_done, calmed, ring_passed` and the rocket's `landed` (connected by name on any non-player node in the level).
  - Every sound is an event string, `"sfx <name>"` or `"sfx <name> <p1|p2>"`, logged in `Sfx.played` (the tests count these).
- **`player.gd`:** signals `jumped`, `dashed`, `landed`, `pinged` with their emits, plus `LAND_AIR_TIME` (0.25 s) and `_air_time`. `landed` fires only after at least 0.25 s in the air, so spawning and small step-downs make no landing sound.
- **`main.gd` (5 lines):** preload and `var sfx`. In `_ready` it is created next to the HUD and wired: `sfx.forwarded → net.send_event` (host) and `net.event_received → sfx.play_event` (client). `sfx.bind(level)` goes right after `hud.bind(level)`. `_on_net_event` is untouched, and `play_event` ignores non-`sfx` events such as "kazoo".
- **New `game/tests/test_sfx.gd` (7 tests).**

## Decisions
- **Pause and online client use one rule:** a sound comes from a level signal only while `level.can_process()`. That covers the pause menu (whether it disables the level or pauses the tree) and the online client, whose level never runs. That matters because snapshots call `net_set`, and a drawing's `net_set` emits `state_changed` every tick. The client plays only what the host forwards. Sounds already playing finish (they're at most 0.7 s long).
- **Online:** the host's Sfx emits `forwarded(event)` for each sound it plays, and main sends it with the existing reliable `net.send_event`. `send_event` only sends as a host with a partner, so offline and on the client it does nothing.
- **No clipping:** a pool of 6 `AudioStreamPlayer`s (an idle one is preferred; otherwise the oldest is cut off). Each sound is normalized to a 0.8 peak and played at −14 dB, so all 6 voices at peak sum to 0.96 at most. As a second guard, a runtime-created `Sfx` bus has an `AudioEffectHardLimiter` (−1 dB ceiling) and sends to Master.
- **Both players down:** each respawn plays "respawn" and the revive that follows on the same frame is suppressed, so no misleading revive chime plays.
- **"Success" is the wake-up, not the coloring:** coloring in is already the tool sound. Re-waking a frozen drawing chimes again.
- **Headless:** with the Dummy audio driver (headless runs, or a machine with no audio device) Sfx logs and assigns the stream but doesn't call `play()`. Under `--fixed-fps` a test run quits faster than real time, and unfinished playbacks were reported as leaked ObjectDB instances at exit. Without this, test_main_flow printed that warning. I checked the real path once on CoreAudio with no window and the master bus at −80 dB: 11 requests kept all 6 voices busy, the limiter bus was present, and every voice finished within 1.5 s.

## Tests (`game/tests/test_sfx.gd`)
- `test_every_event_plays_its_sound`: the 11 sounds, driven by `Input.action_press` where there's a control (jump, then the landing, dash, tool, ping, holding grab to revive, falling below the kill height to respawn). Checkpoint, a drawing's color then toot, and completion are called on the game state or the drawing. Also checks there's no landing sound mid-air and no success on coloring alone.
- `test_gadgets_cue_the_success_sound`: the ch3 bell, the ch1 rocket ring (a signal with an argument), and a ch6 paint shape.
- `test_both_down_respawn_plays_respawn_not_revive`, `test_no_sounds_while_paused`, `test_nothing_clips` (headroom arithmetic, pool size, the limiter, every stream's peak), and `test_wren_and_ollie_sound_different` (zero-crossing rate).
- `test_online_client_plays_the_hosts_sounds`: two `main.tscn` instances. The host plays every event and the events it forwards are captured. It also checks that `forwarded` is connected to `net.send_event`. The client (`net.mode = "client"`, level mirrored) gets them through `net.event_received` (what NetSession emits on arrival) and must play exactly that list. Its mirrored drawing changing state through `net_set` and a checkpoint signal must play nothing. The ENet transport itself isn't exercised here. It's the same path the kazoo note already uses, which the two-process online test covers.
- **Revert check:** each of 14 mutations makes at least one test fail. They were: the pause/client gate, revive suppression, each main hook (bind, forward, play), each player emit (jump, dash, land, ping), the gadget list, paint detection, per-player pitch, the landing air time, and the headroom.

## Web
- The web export builds (`tools/export-builds.sh web`, exit 0). I haven't heard it in a browser.
- On the web, Godot plays `AudioStreamWAV` as Web Audio samples by default (`audio/general/default_playback_type.web`), and bus effects don't apply in that mode. So the hard limiter doesn't run in the browser; the −14 dB / 0.8-peak headroom is what keeps it clean there. Per-player pitch is baked into the samples, so it doesn't depend on `pitch_scale` support.
- The browser only starts audio after a user gesture. The existing "click the game once" step already covers this.

## Results
- Full suite at 16af6ef: 53 files passed, 0 failed, no leak warnings. The self-check passes.
- `tools/run-online-test.sh` passes. Port 24565 is shared with other worktrees' runs, so a concurrent online test makes `test_net_snapshot` fail with "Couldn't create an ENet host". That happened once here; it passed when rerun alone.
- **End-to-end over real ENet** (a temporary print in `play_event`, reverted and never committed): during the two-process online run, the host played 183 sounds and the client played the same 183. That covered jump and land for both players, tool for both, success, checkpoint and complete.
- The web export at 16af6ef builds (exit 0).

## Left over
- Prologue (switch plate, lamp), Chapter 4 (ink blocks, shadows) and Chapter 5 (swap, blank) gadgets have no signals, so their gates make no success sound. Adding signals there is outside this piece's files.
- There's no volume setting (out of scope).
- **For docs/08:** "Placeholder sounds are generated in code (scripts/audio/sfx.gd); Wren's are higher and brighter, Ollie's lower and rounder. Online, the joining machine plays the host's sounds."
