# 08 · Chapter 1 Prototype

A playable gray-box prototype of Chapter 1's co-op loop, built in **Godot 4.7.2**: Wren's **Crayon** colors in dotted outlines, and Ollie's **Kazoo** wakes drawings up and freezes them. It has four challenge rooms, split-screen, and gamepads first. Its job is to answer the roadmap's Phase 1 gate (see [Roadmap](06-roadmap.md)): *do pairs know what to do quickly, and is doing it together fun?*

![Room 1: Wren crosses the frozen caterpillar](../design/renders/prototype/04-room1-bridge.png)

| | |
|---|---|
| ![Room 1 cue](../design/renders/prototype/03-room1-cue.png) | ![Room 2 bird](../design/renders/prototype/05-room2-bird.png) |
| ![Room 4 rain](../design/renders/prototype/06-room4-rain.png) | ![Complete](../design/renders/prototype/07-complete.png) |

*Real renders from the game (`tools/capture-screenshots.sh`). Left half: Wren's camera. Right half: Ollie's.*

---

## How to play

### In the Godot editor (any computer)
1. Install **Godot 4.7.2** (the standard build, not .NET) from godotengine.org.
2. Open `game/project.godot` and press **F5**.

### In a browser
1. Export the web build: `tools/export-builds.sh web` (output: `exports/web/`).
2. Serve it locally (it's single-threaded, so no special headers are needed):
   ```bash
   python3 -m http.server 8765 --bind 127.0.0.1 --directory exports/web
   ```
3. Open http://127.0.0.1:8765 and click the game once. Browsers only report a gamepad after one of its buttons is pressed on the page.

### On a Mac
1. Export with `tools/export-builds.sh` (output: `exports/macos/the-margins-prototype.zip`, with its checksum in `SHA256.txt`). Check the checksum before opening: `shasum -a 256 the-margins-prototype.zip`.
2. Unzip, then open **The Margins Prototype.app**. The app is ad-hoc signed but not notarized, so macOS blocks the first launch. Allow it the way Apple documents for macOS 15 and later:
   - Try to open the app once, and close the warning.
   - Open **System Settings → Privacy & Security**, scroll to Security, and click **Open Anyway** for The Margins Prototype.
   - Confirm with your password.
   - Don't turn off Gatekeeper or use other workarounds.
3. The Mac build is exported by script but **hasn't been launched yet**. Run the first-run checklist below.

## Controls

Gamepads are the primary input. The keyboard is a fallback for testing.

| Action | Gamepad | Keyboard: Wren | Keyboard: Ollie |
|---|---|---|---|
| Move | Left stick / D-pad | W A S D | Arrow keys |
| Jump (hold while falling to glide) | A | Space | Right Shift |
| Use tool (Crayon / Kazoo) | RT or RB | E | / |
| Start / confirm / play again | Start | Enter | Enter |

- **Joining:** on the join screen, each pad that presses A takes the next free player, so with two pads the first is Wren and the second is Ollie. On a keyboard, Wren joins with Space and Ollie with Right Shift, and a keyboard player keeps their slot. When both are ready, press Start.
- **Rejoining:** if a pad disconnects, the game pauses. Reconnecting the same pad resumes play, or any pad can press A to take that player back. Other pads are ignored during play.
- **Aim assist:** there's no aim button. Each tool picks the best target in front of you, shown by a yellow ring (see [Tuning](#tuning)).
- Jump can't skip the title or results screens; only Start does.

## The rules on screen

| You see | Meaning | Whose job |
|---|---|---|
| Faint orange shape with a **dashed orange outline** + orange ▲ | An uncolored drawing | **Wren:** color it in |
| Colored drawing with a blue ● and **Zzz** | Colored in, asleep | **Ollie:** wake it |
| Moving drawing, no cue | Awake, doing its one thing | **Ollie:** freeze it at the right moment |
| Blue ● with **||** | Frozen | Ollie can wake it again |
| Yellow ring | The drawing your tool will hit | — |

Wren can keep **two drawings colored** at once (shown as "Drawings 1 / 2" in her corner). Coloring a third fades the oldest back to an outline.

## Rooms

Progress runs along one path. Rooms 1–2 are at ground level, and rooms 3–4 sit on a plateau 6 m up that only the bird can reach.

| Room | What happens | Challenge type | Design intent |
|---|---|---|---|
| **1 · Caterpillar bridge** | A 10 m lava gap. Wren colors the caterpillar, Ollie wakes it, it stretches across, and Ollie freezes it while it spans the gap. | Sequence + timing | Teach the whole loop in one moment: she makes it, he brings it to life. |
| **2 · Bird elevator** | Wren colors the bird, both hop on, and Ollie wakes it from on board. At the top, step off (or Ollie freezes it). | Hold & go | Ride together; Ollie's kazoo works on the drawing under his feet. |
| **3 · Two-drawing juggle** | Three 10 m gaps in a row with 5 m platforms between. Only two drawings stay colored, so Wren recolors ahead as older bridges fade. | Juggle | Plan who goes first; keep track of which drawings you still need. |
| **4 · Rain-cloud stairs** | Wren colors the cloud overhead and Ollie wakes it. Its rain grows four flowers into stairs up to the goal ledge. Freezing the cloud stops the rain. | Sequence | Aim up; build the way forward together. |
| **Goal** | Both players stand at the flag. | — | Results show time and respawns. |

**Nobody crosses alone:** a solo best effort (full run-up, a last-moment coyote jump and a held glide) falls short of every gap. That holds from a ledge and off a caterpillar Wren colored herself, which stays asleep and curled on the near ledge. This is checked by a test.

**Timing matters:** freezing the caterpillar too early leaves the gap too wide to jump. The test sweep finds 15% and 30% of the stretch fail, while 45% or later works (jumping off the head for the last part). That's about 3 seconds of every 5-second cycle.

**No soft-locks:** if the bird fades, Wren can recolor it from the plateau edge.

**Falling in lava** respawns that player at the latest checkpoint either player has reached, so a partner who's behind catches up. That's deliberate: it prevents soft-locks, and it's safe because nobody can reach a new checkpoint alone. There's one at the start of each room and one on each platform in room 3.

## Tuning

Values are copied from `game/scripts/game/player.gd`, `game/scripts/level/level_data.gd`, the drawing scripts and `game/scripts/core/targeting.gd`. Change them there.

| Area | Value |
|---|---|
| Run speed / acceleration | 5.5 m/s / 40 m/s² |
| Jump velocity / gravity | 6.5 m/s / 20 m/s² (apex ≈ 1.06 m) |
| Glide | fall speed capped at 3.0 m/s while jump is held |
| Coyote time | 0.12 s |
| Lava gap | 10 m (the best solo jump + glide falls short even when launched off a curled caterpillar) |
| Caterpillar | curled 1.2 m, fully on the near ledge (tail 1.7 m before the edge) → full 12.7 m (head 1 m onto the far side); 2.4 m wide, 0.6 m tall |
| Caterpillar cycle | extend 1.6 s → hold full 1.2 s → retract 1.6 s → curled 0.6 s (5.0 s) |
| Freeze window | a freeze from ≈ 45% of the stretch onward is crossable (about 3 s per 5 s cycle); 15% and 30% fail (tested) |
| Bird | 2.4 × 2.4 m platform, ground ↔ 6 m; starts with a 1.5 s rest, rises 3 s, holds 1.5 s at the top, descends 3 s |
| Flowers | grow 0.6 m/s while it rains, to 0.9 / 1.8 / 2.7 / 3.6 m; goal ledge 4.5 m above the plateau |
| Crayon limit | 2 colored drawings |
| Aim assist | 9 m range; ±50° to the side, ±80° up/down, or directly over/under within 1 m; else the drawing you stand on; else anything within 4 m |
| Stick deadzone | 0.2 |

A scripted perfect run (the test bot) finishes the chapter in about **39 seconds** of game time. Humans will take several minutes.

## Playtest script

Run with **8–10 pairs**, ideally one experienced player plus one less experienced player per pair. Record both screens and both voices.

1. **Setup (2 min):** explain only "two players, each has one tool". Don't explain the tools or cues.
2. **Play (10–20 min):** start a timer when each room begins. Don't help unless a pair is stuck for 2 minutes.
3. **Watch for:**
   - The **time until the first correct action** in each room. The roadmap gate is ~10 seconds.
   - Who talks first, and how ("color it!", "now, freeze it!").
   - Missed freezes, falls, and confusion about whose job something is.
   - Whether either player seems to be waiting around.
4. **Survey (each player, separately):**
   - How fun was it to play together? (1–5)
   - Did you always know what to do next? (1–5, and where you didn't)
   - Did you ever feel like the helper rather than a partner? (yes/no, and when)
   - Which moment was the best? Which was the most frustrating?
   - Wren players: was coloring in satisfying? Ollie players: was the kazoo as fun as the crayon?
5. **Log:** fill in the table per pair.

| Pair | Room 1 first action (s) | Room 1 / 2 / 3 / 4 time | Respawns | Fun (avg) | Knew what to do (avg) | Felt like the helper? | Notes |
|---|---|---|---|---|---|---|---|

## First-run checklist (Mac + gamepads)

- [ ] The zip's checksum matches `SHA256.txt`.
- [ ] The app opens after "Open Anyway".
- [ ] Both gamepads join (first A = Wren, second A = Ollie), and each moves the right character.
- [ ] RT and RB use the tool; Start begins and restarts the game.
- [ ] Unplug one pad mid-game: it pauses and offers "press A to rejoin".
- [ ] The chapter can be finished, and the results screen shows time and respawns.

## Known limitations

- Gray-box art: crayon materials and outlines only. No sound, music or voice yet.
- **Double jump isn't in the prototype** (the gameplay doc lists it), because it would let one player skip gaps. Revisit it with the gap tuning.
- No online play. It's local split-screen only.
- Aim is automatic; there's no manual aim (LT) yet.
- Two players on one keyboard can hit key-ghosting on some keyboards. Gamepads are recommended.
- The Mac build hasn't been launched yet (see the checklist).

## For developers

| Task | Command |
|---|---|
| Run all game tests (headless, one process per file) | `tools/run-godot-tests.sh` |
| Prove the test runner catches failures | `tools/run-godot-tests.sh --self-check` |
| Run specific test files | `tools/run-godot-tests.sh game/tests/test_room1_sim.gd` |
| Re-copy colors after editing `design/palettes.json` | `python3 tools/sync_palette.py` |
| Render the screenshot tour (needs `xvfb-run` + Mesa) | `tools/capture-screenshots.sh` |
| Export Web + macOS (verifies the templates' official SHA-512) | `tools/export-builds.sh` |
| Browser smoke test of the web export | `node --test tests/e2e/web-smoke.test.cjs` |

Set `GODOT=/path/to/godot` if Godot 4.7.2 isn't on your PATH as `godot`. All scripts refuse other versions. The test and export scripts work on Linux and macOS. Screenshot capture needs Linux (Xvfb + Mesa).

**Code map**
- `game/scripts/core/`: pure rules, each unit-tested: drawing state, motion curve, crayon limit, aim assist, input, palette.
- `game/scripts/game/`: players, drawings (caterpillar, bird, cloud, flowers), tools, zones, game state.
- `game/scripts/level/`: the chapter as data (`level_data.gd`) and the builder.
- `game/scripts/render/`, `game/scripts/ui/`, `game/scripts/main.gd`: looks, cue markers, cameras, HUD, split-screen and game flow.
- `game/tests/`: 16 test files, including a full chapter playthrough driven only by simulated controller input.
