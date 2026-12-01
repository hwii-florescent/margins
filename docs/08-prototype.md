# 08 · The Gray-Box Game

The whole game as a playable gray box, built in **Godot 4.7.2**: the Prologue, all six chapters, two Doodle Duels, split-screen with gamepads first, and LAN online play. Every chapter gives Wren and Ollie a new tool pair, and every co-op room is built so that one player alone can't finish it (each chapter has a test that proves at least one of these). Art is gray-box only: crayon materials, outlines and the ▲/● cues. Its job is to answer the roadmap's Phase 1 gate (see [Roadmap](06-roadmap.md)): *do pairs know what to do quickly, and is doing it together fun?*

![Room 1: Wren crosses the frozen caterpillar](../design/renders/prototype/04-room1-bridge.png)

| | |
|---|---|
| ![Room 1 cue](../design/renders/prototype/03-room1-cue.png) | ![Room 2 bird](../design/renders/prototype/05-room2-bird.png) |
| ![Room 4 rain](../design/renders/prototype/06-room4-rain.png) | ![Complete](../design/renders/prototype/07-complete.png) |

*Real renders from the game (`tools/capture-screenshots.sh`; the tour still covers Chapter 1's rooms 1–4 only). Left half: Wren's camera. Right half: Ollie's.*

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


### The flow: title → chapter select → join → play → results
1. **Title.** Press Start (or Enter). Outside the browser, the title offers three choices: *Play on this couch*, *Host a LAN game* and *Join a LAN game* (Up / Down to choose).
2. **Chapter select.** Up / Down (arrow keys, D-pad or left stick) picks one of nine entries in this order: Prologue · The Attic, Chapter 1 · Crayon Country, Chapter 2 · The Cardboard Kingdom, Chapter 3 · The Panel Seas, Chapter 4 · Notebook Nights, Chapter 5 · The Unfinished, Chapter 6 · A New Page, Doodle Duel · Giant Tic-Tac-Toe, Doodle Duel · Hopscotch Race. Chapter 1 is selected first. Start plays it.
3. **Join.** Each pad that presses A takes the next free player, so with two pads the first is Wren and the second is Ollie. On a keyboard, Wren joins with Space and Ollie with Right Shift, and a keyboard player keeps their slot. The screen shows each player's tool for that chapter. When both are ready, press Start.
4. **Pause.** During play, Start on any pad, Enter, or Esc / the pad's Back button pauses for both players. The menu offers *Resume*, *Restart from checkpoint* (both players respawn at the latest checkpoint) and *Quit to chapter select*. Up / Down (arrow keys, D-pad or left stick) move the highlight, and A or Enter picks. Start, Esc or pad Back resumes. While paused, nothing moves and the clock stops. Online, either player can pause and both machines show the menu; Quit on the joining machine leaves the online game, and on the host it takes both players to chapter select.
5. **Results.** Chapters show the time and the number of respawns. Duels show the winner and the saved score instead. Start plays the same entry again; **Esc or the pad's Back button** goes back to chapter select (pad B is only ever dash).

- **Rejoining:** if a pad disconnects, the game pauses. Reconnecting the same pad resumes play, or any pad can press A to take that player back. Other pads are ignored during play.
- Jump can't skip the title or results screens; only Start does.

### Online (LAN)
Online play runs over ENet on **UDP port 24565**, on the same local network. It isn't available in the browser build (browsers have no ENet), so the title there shows only Start.

- **Host:** choose *Host a LAN game*. You play **Wren**. The screen shows your LAN address and the port while it waits for Ollie. Esc / pad Back cancels. Once Ollie connects, the host chooses the chapter and starts play, exactly as on a couch.
- **Join:** choose *Join a LAN game*. You play **Ollie**. Type the host's address (digits and dots, Backspace; it starts as 127.0.0.1), or use Left / Right to change its last number, then press Start (or Enter) to connect. Ollie sees which chapter the host has selected. On the join screen, each player presses A (or Space) on their own machine, and the host presses Start once both are ready.
- **Controls on the joining machine:** every local control works as Ollie: Wren's keys (WASD, Space, E...), Ollie's keys (arrows, Right Shift, /...) and any gamepad. A gamepad's right stick turns Ollie's camera. The split-screen layout is the same on both machines.
- **Who decides what:** the host runs the whole simulation and sends a full, compressed snapshot every physics tick (60 Hz; each packet stays under 1100 bytes, one network fragment); the joining machine sends its input whenever it changes and mirrors what the host sends. Only the host picks chapters, starts play and chooses "again" (Start) or another chapter (Esc / pad Back) on the results screen, which shows on both machines.
- **Leaving:** on the joining machine, Esc / pad Back leaves the game from any menu (every panel says so). On the host, Esc / pad Back on chapter select ends the session. The Esc press that frees a captured mouse only frees the mouse. If either side drops, the other returns to the title with a message saying why ("Ollie disconnected", "The host disconnected", "Couldn't reach the host").

## Controls

Gamepads are the primary input. The keyboard is a fallback for testing. Every keyboard binding is unique across both players (a test checks this).

| Action | Gamepad | Keyboard: Wren | Keyboard: Ollie |
|---|---|---|---|
| Move (relative to your camera) | Left stick / D-pad | W A S D | Arrow keys |
| Jump (hold while falling to glide) | A | Space | Right Shift |
| Use tool (hold for tools that charge) | RT | E | / |
| Dash | B | Q | . (period) |
| Grab, carry, throw; hold to revive or hold a ladder | X | F | ; (semicolon) |
| Ping | RB | R | ' (apostrophe) |
| Turn camera | Right stick left / right | Mouse, or Z / C | [ / ] |
| Tilt camera | Right stick up / down | Mouse, or T (up) / G (down) | P (up) / L (down) |
| Start / confirm / play again | Start | Enter | Enter |
| Pause (in play) / resume | Start or Back | Enter or Esc | Enter or Esc |
| Back (results → chapter select; leave online) | Back (Select / View) | Esc | Esc |

- **Camera:** each player's camera orbits their own character, a full 360° turn and a clamped tilt. Moving always follows your camera. The mouse only turns Wren's camera, and only while she plays on the keyboard: click the game to capture the mouse, and Esc releases it (that press does nothing else). On a joining machine online, every local look control, the mouse included, turns Ollie's camera. A pad's right stick turns only its own player's camera.
- **Aim assist:** there's no aim button. Each tool picks the best target in front of you, shown by a yellow ring.
- **Hands full:** while carrying something you can't jump or dash.

## Moves everyone has

| Move | How it works |
|---|---|
| **Dash** | A flat burst along your facing: 13 m/s for 0.16 s (about 2 m), then back to run speed. Cooldown 0.8 s. You get one dash per stretch off the ground: a dash that carries you off an edge uses it up, and landing gives it back. No gravity during the burst. No dash while carrying, holding a heavy object or climbing. |
| **Grab, carry, throw** | Press grab next to a carriable object (within 1.2 m, in front of you) to lift it over your head; press again to throw it (6 m/s forward and 4 m/s up). Players walk through carriables, so they're never a step stool. A carriable that falls out of the world returns to where it started. |
| **Heavy objects** | A heavy object (the Prologue's trunk) moves only while both players hold grab within 0.9 m of it and walk the same way. Holders walk at 2.5 m/s. |
| **Ladder** | Climb by pushing forward into it, but only while the *other* player holds grab within 1.6 m of its base or its top. It turns yellow while held and shows "▲ hold ●" otherwise. |
| **Revive** | A knocked-down player lies flat and can't move or use anything. The partner stands within 1.5 m and holds grab for 2 s; a 12-segment ring over the downed player fills up, and letting go resets it. **If both players are down, both respawn** at the active checkpoint. |
| **Ping** | Drops your marker (Wren's orange ▲, Ollie's blue ●, drawn through walls) on your tool's current target, or else on the first surface 20° below your facing, up to 14 m away, for 3 s. Each player has one; a new ping moves it. |

## The rules on screen

| You see | Meaning |
|---|---|
| Anything **orange with a ▲** | Wren's job (her tool works on it) |
| Anything **blue with a ●** | Ollie's job |
| Yellow ring | The target your tool will hit if you press it now |
| A ring of segments over a player lying flat | They're down: the partner holds grab next to them to revive |
| "▲ hold ●" on a ladder | Nobody holds it; one player holds grab at the base or top while the other climbs |
| Your corner of the HUD | Your name, then your tool, then its state (for example "Drawings 1 / 2", "Ink left 2", "Steering"), then yours: "DOWNED · revive 40%", "carrying" or "holding" |
| Your character turns see-through | A wall pushed your camera very close (under about 1.2 m); only your own screen fades you |
| Short blips | Placeholder sounds for jump, dash, landing, tool, ping, downed, revive, respawn, a success (something wakes, opens or rings), checkpoint and chapter complete. Wren's are higher and brighter than Ollie's. |

**Chapter 1's drawing cues:**

| You see | Meaning | Whose job |
|---|---|---|
| Faint orange shape with a **dashed orange outline** + orange ▲ | An uncolored drawing | **Wren:** color it in |
| Colored drawing with a blue ● and **Zzz** | Colored in, asleep | **Ollie:** wake it |
| Moving drawing, no cue | Awake, doing its one thing | **Ollie:** freeze it at the right moment |
| Blue ● with **\|\|** | Frozen | Ollie can wake it again |

**Shared rules everywhere:**
- **Nobody crosses alone.** One player's best reach with every move is about 7.2 m on the flat, plus about 1.8 m for every metre the far side is lower (the farthest chain is a run off the edge, a last-moment coyote jump, a held glide and a late air dash, which stops the fall for its 0.16 s). Every gap a player must not cross solo is wider than that (the tightest are Chapter 2's 14 m relay legs, by about 0.4 m, and its 8 m gaps, by about 0.8 m), and walls reach past the open floor edges so nobody jumps around their end. `test_moves_reach.gd` checks the reach budget, and each chapter's tests try its gates with the sim helpers `solo_can_cross` and `solo_can_go_around`.
- **Falling in lava** (red) respawns that player at the latest checkpoint either player has reached, so a partner who's behind catches up. That's safe because nobody can reach a new checkpoint alone.
- **The goal** is a flag. Both players standing in its zone completes the chapter.

## Prologue · The Attic *(hands only)*

Teaches the shared moves through everyday teamwork. Checkpoints are at the start, on the ledge and at the top of the ladder wall.

| Room | What each player does | Design intent |
|---|---|---|
| **1 · The trunk** | A 1.7 m ledge is too high to jump (a standing jump reaches about 1.06 m). Both grab the trunk (0.8 m tall, 9.5 m from the ledge), walk it against the ledge, then jump trunk → ledge. | Grab and move together. |
| **2 · The ladder** | A 4.5 m wall. Ollie holds the ladder at the base while Wren climbs; then Wren holds it from the top while Ollie climbs. | Take turns being the helper. |
| **3 · The blackout** | A 13.6 m dark pit over lava. The flashlight (a carriable lamp) shines only while carried, in a 12 m radius, and shows three hidden stepping stones (2.4 m deep, 1.6 m gaps). The carrier can't jump, so the other one hops across and steps on the far switch, which lowers a full-width bridge for the carrier. | One lights the way, the other goes ahead. |
| **Goal** | Both at the attic window. | |

There's no checkpoint on the far side of the pit, so a fall never carries the lamp-holder across.

## Chapter 1 · Crayon Country *(Crayon + Kazoo)*

Wren's **Crayon** colors in dotted outlines; she can keep **two drawings colored** at once ("Drawings 1 / 2"), and coloring a third fades the oldest back to an outline. Ollie's **Kazoo** wakes a colored drawing so it moves, and tooting again freezes it.

Rooms 1–2 are at ground level, rooms 3–4 sit on a plateau 6 m up that only the bird can reach, and room 5 onward is on a high ledge (y = 10.5) reached by room 4's flower stairs. A scripted run driven only by simulated input finishes in about 79 seconds of game time with no respawns; humans will take much longer.

| Room | What happens | Challenge type | Design intent |
|---|---|---|---|
| **1 · Caterpillar bridge** | A 10 m lava gap. Wren colors the caterpillar, Ollie wakes it, it stretches across, and Ollie freezes it while it spans the gap. | Sequence + timing | Teach the whole loop in one moment: she makes it, he brings it to life. |
| **2 · Bird elevator** | Wren colors the bird, both hop on, and Ollie wakes it from on board. At the top, step off (or Ollie freezes it). | Hold & go | Ride together; Ollie's kazoo works on the drawing under his feet. |
| **3 · Two-drawing juggle** | Three 10 m gaps in a row with 5 m platforms between. Only two drawings stay colored, so Wren recolors ahead as older bridges fade. | Juggle | Plan who goes first; keep track of which drawings you still need. |
| **4 · Rain-cloud stairs** | Wren colors the cloud overhead and Ollie wakes it. Its rain grows four flowers into stairs up to the high ledge. Freezing the cloud stops the rain. | Sequence | Aim up; build the way forward together. |
| **5 · Protect** | Two Erasers chase the nearest standing player and knock them down on touch. Wren colors the lamp and Ollie wakes it; while it shines (awake or frozen) the Erasers shrink and flee to their burrows. Under that light, both bridge gap 5 with the caterpillar the usual way. | Protect | Light first, then build, while the partner revives anyone who gets caught. |
| **6 · Crayon rocket** (set piece) | Both stand on the rocket for 0.5 s and it lifts off on a fixed path through 3 rings. Before each ring one part is missing (left fin, right fin, nose): Wren colors it and it locks in for good, which wakes the booster's blue ● Zzz cue, and Ollie toots to fire it. Missing a ring sends the rocket and both players back to the pad to retry; there's no game over. | Timing under pressure | A ride where both tools still matter every few seconds. |
| **7 · The Scribble Beast** (boss) | The beast fears the dark and knocks over the longest-lit of its 4 lamps every 4 s. Two lamps shining at once add to its calm ("Calm N%"). At 5 s of calm it gets drowsy and a giant nightlight appears (orange ▲). Wren colors it, Ollie wakes it, the beast falls asleep and the gate opens. | Juggle + boss | Both of Wren's drawings must be lamps that Ollie keeps awake. |
| **Goal** | Both players stand at the flag past the gate. | — | |

**Timing matters:** freezing the caterpillar too early leaves the gap too wide to jump. The test sweep finds 15% and 30% of the stretch fail, while 45% or later works (jumping off the head for the last part). That's about 3 seconds of every 5-second cycle.

**No soft-locks:** if the bird fades, Wren can recolor it from the plateau edge. A miss on the rocket is a retry from the pad.

**Proved co-op in tests:** nobody jumps any Chapter 1 gap alone, even off a caterpillar Wren colored herself (it stays asleep and curled on the near ledge); Wren alone can color the room 5 lamp but it never shines; the rocket won't launch with one player aboard; Wren alone can color two arena lamps but the beast never calms.

**Tuning** (from `game/scripts/game/player.gd`, `game/scripts/level/level_data.gd`, the drawing and entity scripts, and `game/scripts/core/targeting.gd`; change them there):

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
| Erasers | chase 2.0 m/s, flee 4.0 m/s, touch reach 0.75 m, chase range 20 m, back off 1.5 s after a knock-down |
| Rocket | 6.5 m/s, rings 26 m apart (4 s per ring), rising +4 / +7 / +4 m |
| Scribble Beast | knocks a lamp every 4 s; needs 2 lamps at once for 5 s of calm in total |
| Room 5 / pad / arena | 18 m deep / 8 m deep / 18 × 18 m |

## Chapter 2 · The Cardboard Kingdom *(Tape Gun + Scissors)*

- **Wren's Tape Gun:** tap at an orange ▲ anchor, then at a second one, and a strip of tape stretches between them (range 18 m, 65° to either side). A strip to a flap's anchor is a *strap* that pulls the flap level; a strip that slopes 10° or less is a *bridge* (2.4 m wide); a steeper one is a *zipline* whose trolley carries riders from the first anchor to the second. It leaves 0.8 s after someone boards, so both can hop on, and returns after 1.5 s empty. Shot order sets the direction, so a zipline can also reel someone *up*. She keeps at most 2 strips; a third removes the oldest.
- **Ollie's Scissors:** tap at a blue dashed "cut here" line ● (9 m reach). With no line in reach, they snip the nearest tape strip.

| Room | What each player does | Design intent |
|---|---|---|
| **1 · Flap bridge** | Ollie cuts the tall flap at the 8 m gap, and it dangles. Wren tapes the flap's ▲ to the far ▲ and the strap pulls it level. | He cuts it loose, she fixes it in place. |
| **2 · Counterweight lift** | Wren stands on the green lift. Ollie cuts the rope by the hanging crate (out of scissor reach from the lift). The crate drops and the lift rises to the 6 m ledge. Up top, Wren tapes from the crate's ▲ to the tall tower ▲, and the trolley reels Ollie up. | Each lifts the other. |
| **3 · Zipline relay** | Two legs. On each ledge Ollie cuts the door in the cardboard wall, Wren tapes a zipline down across a 14 m gap, and both ride it. | Ride together. |
| **4 · Castle climb** | Wren tapes a level bridge over an 8 m gap; Ollie cuts the ramp flap loose so it unfolds down the 3 m tower; both climb to the goal. | Both tools in one room. |

**Tuning:** `ch2/strip.gd` (bridge slope 10°, trolley 6 m/s, leaves after 0.8 s, returns after 1.5 s), `ch2/tape_gun.gd` (18 m, 65°, 2 strips), `ch2/lift.gd` (3 m/s), `ch2/flap.gd` (4 rad/s).

**Proved co-op in tests:** Wren can't bridge the first gap alone, Ollie can't cross on the dangling flap, and Ollie can't ride the lift he cuts.

## Chapter 3 · The Panel Seas *(POW! Gloves + Speech Bubbles)*

- **Wren's POW! Gloves:** hold the tool to charge (1 s to full), release to punch a shockwave straight ahead. Reach grows from 3 to 8 m and launch speed from 4 to 14 m/s with charge. It hits things within 1.5 m of its line and 1 m above or below her chest. It rings bells and launches bubbles; it doesn't launch players.
- **Ollie's Speech Bubbles:** tap to put a bubble platform 1.6 m in front of him, only from solid ground (never from a bubble or mid-air, so he can't climb his own bubbles). Bubbles rise 0.4 m/s and pop after 6 s, turning magenta for the last 1.2 s. At most 3; a fourth pops the oldest. A POW shoves a bubble along with whoever rides it.

| Room | What each player does | Design intent |
|---|---|---|
| **1 · Bubble ferry** | At the 16 m gutter Ollie makes a bubble and hops on; Wren charges and POWs it across. On the far side he steps on the blue ● button, which drops the cyan bridge for her. | He makes the platform, she launches it with him on board. |
| **2 · Bubble stairs** | Ollie puts up bubbles one after another (older ones are higher); Wren hops up them and POWs the high bell (3.5 m up, out of reach from the ground or a jump), which opens the magenta gate. | He builds, she climbs. |
| **3 · Return to sender** | Once someone is past the gate, the pirate hull's cannon fires along the left lane (a hit sends you to the checkpoint). Ollie's bubble catches a cannonball, which stops rising and gets a fresh lifetime; Wren POWs it back into the hull, which sinks and opens the way to the goal. | Catch and return, under fire. |

**Tuning:** `ch3/bubble.gd` (rise 0.4 m/s, life 6 s, drag 0.8), `ch3/pow_gloves.gd` (charge 1 s, reach 3–8 m, speed 4–14 m/s), `ch3/cannon.gd` (every 2.5 s, 6 m/s, 14 m range).

**Proved co-op in tests:** Ollie can't cross the gutter off a risen bubble alone, Wren can't ring the bell with a jumping full-charge punch, and Ollie alone can't sink the ship.

## Chapter 4 · Notebook Nights *(Clicky Pen + Desk Lamp)*

A tall page at x = 0 splits the notebook for the whole chapter: Wren walks the left side, Ollie the right, and his lamp shines through the page.

- **Wren's Clicky Pen:** one press flips every orange-inked object within 8 m of her, on both sides of the page, between solid and see-through. Objects in reach show the yellow ring.
- **Ollie's Desk Lamp:** press to switch it on or off. The beam follows his facing (range 16 m, 40° to either side). Every prop it reaches casts a solid shadow on Wren's side of the page. Walking turns the beam with him, so he stands still while she uses the shadows. Lamp props and lamp spots carry ●; a lit prop gets the yellow ring.

| Room | What each player does | Design intent |
|---|---|---|
| **1 · Shadow stairs** | Ollie stands on the blue ● lamp spot facing the page and lights four pencils. Their shadows make 0.9 m steps up Wren's 4.5 m cliff. From the top she clicks Ollie's orange ink gate (a 4 m wall in his lane) see-through. | He builds her stairs; she opens his way. |
| **2 · Light gate** | Both lanes have a 10 m lava gap. A solid ink wall blocks the light between Ollie's second lamp spot and a ruler. One click lets the light through, so the ruler's shadow bridges Wren's gap, and also makes Ollie's ink bridge solid. He holds the light until she's across, then walks his own bridge. If he leaves early, she falls. | One click, two bridges, and patience. |
| **3 · Rhythm crossing** | Ollie's lane has three ink platforms over lava, starting solid / see-through / solid, the solid ones 10 m apart. He jumps, and while he's in the air she clicks ("Ready? ...Click!"), so the next platform appears under him. Two clicks get him across. Wren walks a solid floor beside him. | Call and response timing. |

**Tuning:** `ch4/build.gd` (step rise 0.9 m, spacing 2.0 m; cliff 4.5 m; light gap 10 m), `ch4/clicky_pen_tool.gd` (reach 8 m), `ch4/desk_lamp_tool.gd` (16 m, 40°, beam drawn 7 m long), `ch4/shadow_caster.gd` (shadow 1.6 m deep; aiming at an angle slides a shadow along the page).

**Proved co-op in tests:** alone, Wren can't climb the cliff and Ollie can't pass his ink gate; each player alone falls at the light gap; and Ollie alone can't jump the rhythm crossing.

## Chapter 5 · The Unfinished *(Pencil + Ink, then swapped)*

- **Pencil:** traces the aimed blue construction line into a solid sketch that lasts 5 s. It keeps one sketch: tracing a new line fades the last one. It only traces with your feet on the ground or on ink, never mid-air or from a sketch.
- **Ink:** inks the aimed sketch so it stays for good. Ink is limited; the HUD shows "Ink left N".
- On a line the cue follows whoever holds the pencil; on a sketch it follows whoever holds the ink.

Every crossing has two blue lines over red lava. The first starts 1 m from the ledge. The second is 10.5 m from the ledge, out of pencil reach and jump range from there.

| Room | What each player does | Design intent |
|---|---|---|
| **1 · Sketch bridge** (Wren pencils, Ollie inks, 2 ink) | She traces line A from the ledge and he inks it. Standing on the ink, she traces line B, and both cross it within 5 s (or he spends his spare ink on it). | Temporary plus permanent. |
| **2 · The swap** | A paper wall blocks the way until both stand on the orange/blue swap pad. They trade tools, the ink refills to 2, the cues flip to the new holders, and the wall lifts. The HUD then reads "WREN · Ink" and "OLLIE · Pencil". | Walk in each other's shoes. |
| **3 · The Blank** (Ollie pencils, Wren inks, 2 ink for 2 crossings) | Once someone passes the trigger, the Blank (a white wall shown as a see-through haze and a whitened page) appears 6.5 m behind them and advances at 1 m/s, erasing every line it reaches. If it catches anyone, or someone respawns behind it, the room resets: the wall goes back, the lines and ink are restored, and both respawn at the checkpoint. It stops just before the goal. | The same job, now under pressure. |

**Tuning:** `ch5/pencil_tool.gd` (sketch 5 s), `ch5/build.gd` (first line 8.5 m, second 8 m, 1 m gaps, ink 2 + 2), `ch5/blank.gd` (1 m/s, catch margin 0.3 m).

**Proved co-op in tests:** Wren alone with the pencil can't cross, one player alone can't jump the 10 m and 10.5 m line gaps, and nobody gets round the swap wall, which runs 4 m past both floor edges.

## Chapter 6 · A New Page *(the Shared Brush)*

Both players ride a giant paintbrush through a white world. The brush holds both riders in their seats, so nobody walks or falls; sticks and RT drive the brush instead.

- **Steerer** (back seat, on the handle): the move stick drives the brush forward, back and sideways.
- **Painter** (front seat, over the bristles): RT shoots their color at the blank shape in front (normal aim assist; the stick turns the aim). Blank shapes carry the painter's sign and the yellow ring. The HUD line under each name says "Steering" or "Painting".
- **The rule:** the brush rolls only where both its tip and its tail have ground or a painted shape under them, so a blank gap stops it.

| Room | What each player does | Design intent |
|---|---|---|
| **1** | Wren steers, Ollie paints `bridge_1` (centered) and `bridge_2` (offset 3 m to the side, so the steerer has to line up with it). | One tool, two jobs. |
| **2** | The swap point (also the checkpoint) swaps the seats. Ollie steers, Wren paints the hill (a ramp up 3 m) and the cloud (offset 2 m the other way). | Trade jobs. |
| **Final stroke** | Under a blank sun, both hold RT together for 1.5 s (the HUD shows a percentage; letting go resets it). Every shape, the floors and the sun come back in color, and the chapter completes. | The finale needs both hands. |

**Tuning:** `ch6/brush.gd` (6 m/s forward, 4 m/s sideways, half-length 1.6 m, final stroke 1.5 s); painting uses the shared aim assist (9 m, 50°). Chapter 6 has no hazards.

**Proved co-op in tests:** steering alone can't pass a blank gap, the steerer's RT doesn't paint, and the final stroke fails with one player holding or if they let go early.

## Doodle Duels

Both duels are head-to-head. The result screen shows the winner and the saved score (for example "WREN wins! / WREN 3 vs. OLLIE 2", or "It's a draw!"). Wins are saved in `user://scoreboard.json`; a missing or broken file reads as 0–0.

| Duel | How to play | Tuning |
|---|---|---|
| **Giant Tic-Tac-Toe** | A 3 × 3 board of 3 m floor tiles. Wren goes first. On your turn, stand on a free tile and press the tool (chalk) to claim it: Wren gets an orange X with a ▲, Ollie a blue O with a ●. A big ▲ or ● over the board shows whose turn it is, and the HUD says "Your turn" or "Wait". Three in a row wins; a full board is a draw. | `duels/tictactoe_board.gd` |
| **Hopscotch Race** | Two courts side by side (Wren left, Ollie right), squares 1–8, each a 0.45 m block you must hop onto. Landing on your next square lights it in your color. Landing past it (a skipped square) sends you back to the start. First to land on square 8 wins. | `duels/hopscotch_course.gd`: squares 2.4 m apart and 1.6 m deep, so a careful hop is one square and a full-speed gliding leap skips one |

## Playtest script

Run with **8–10 pairs**, ideally one experienced player plus one less experienced player per pair. Record both screens and both voices.

1. **Setup (2 min):** explain only "two players, each has one tool". Don't explain the tools or cues.
2. **Play (10–20 min per chapter):** pick one chapter per session, usually the Prologue then Chapter 1. Start a timer when each room begins. Don't help unless a pair is stuck for 2 minutes.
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
   - Wren players: was your tool satisfying? Ollie players: was your tool as fun as hers? (Chapter 1: the kazoo vs. the crayon.)
5. **Log:** fill in the table per pair. The game also writes a log for every chapter or duel played: per-room time and restarts, and per player respawns, falls, downs, revives, pings and idle time (no movement input). Restart from checkpoint counts as a restart; any other trip back to the checkpoint while standing (lava, off the page, a Blank catch, a rocket miss) counts as a fall. It is a JSON file in `playtest/` inside the game's user data: on macOS `~/Library/Application Support/Godot/app_userdata/The Margins Prototype/playtest/`; in a browser it lives in the site's IndexedDB (DevTools → Application → IndexedDB → "/userfs"). Online, only the host writes it. Files are never pruned (each is a few KB); automated runs (tests, the online check, the screenshot tour) write to `test_playtest/` instead.

| Pair | Chapter | Room 1 first action (s) | Time per room | Respawns | Fun (avg) | Knew what to do (avg) | Felt like the helper? | Notes |
|---|---|---|---|---|---|---|---|---|

## First-run checklist (Mac + gamepads)

- [ ] The zip's checksum matches `SHA256.txt`.
- [ ] The app opens after "Open Anyway".
- [ ] The chapter select lists all nine entries, and Up / Down on the D-pad or stick moves through them.
- [ ] Both gamepads join (first A = Wren, second A = Ollie), and each moves the right character.
- [ ] RT uses the tool, B dashes, X grabs, RB pings, and the right stick turns only that player's camera.
- [ ] Moving follows the camera after turning it.
- [ ] A knocked-down player is revived by the partner holding X next to them for 2 s.
- [ ] Start begins a chapter; on the results screen Start plays again and Back goes back to chapter select.
- [ ] Unplug one pad mid-game: it pauses and offers "press A to rejoin".
- [ ] A chapter can be finished, and the results screen shows time and respawns; a duel shows the winner and score.
- [ ] Two Macs on one network: one hosts, the other joins with the host's address, and Chapter 1 plays to the end.

## Known limitations

- **Gray-box art:** crayon materials, outlines and cues only. Sound is placeholder blips generated in code, with no music, voice or volume setting. No line boil or chapter skins on the characters.
- **Out of scope for this pass:** set pieces and bosses for Chapters 2–6 (Chapter 1 has both), the Red Pen stealth and invisible-ink reveal in Chapter 4, the Seventeens boss in Chapter 5, and the Paint-off duel.
- **Double jump isn't in** (the gameplay doc lists it), because it would let one player skip gaps. Dash is in, and every solo gap is still checked against it.
- **No manual aim** (LT, over-the-shoulder) and no mouse-click tool use. Aim is automatic.
- **Shared checkpoints** let a player who falls respawn beside a partner who got ahead. Checkpoints sit past the co-op gates where possible; in Chapter 2 the second relay zipline can be skipped this way.
- **Simplifications:** the Prologue's blackout is lit by radius plus a light, with no real darkness pass. Chapter 4's shadows are a flat projection onto the page, not real light, and its props aren't solid (only their shadows are). Chapter 2's tower anchor and crate have no collision. Chapter 3's POW only shoves bubbles. Erasers have no idle wander, and the Scribble Beast harms only lamps.
- **On a gamepad in Chapter 4**, a slight stick tilt turns Ollie and swings his beam. That's intended ("hold steady"), but it needs a playtest.
- **Menus:** the title and chapter select read the stick per motion event, so a held stick can skip an entry there (the pause menu polls once per push).
- **Online** is LAN only (no internet play, no invites) and isn't available in the browser build. Snapshots are full state with no delta compression or smoothing, which is fine on a LAN. Only objects a chapter's builder created are mirrored, so anything spawned at runtime shows on the joining machine only if an already-synced object shows it. The joining player's yellow aim ring can lag the host by a tick. A gamepad that disconnects on the joining machine during play isn't re-claimed.
- **Recording and screenshots** (`tools/record-playthrough.sh`, `tools/capture-screenshots.sh`) still cover only Chapter 1's rooms 1–4. Run directly on macOS (`-- --screenshot-tour <dir>`), the tour needs its window visible: macOS stops drawing a covered window, and the tour waits until it is drawn again.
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
| Online check: two headless Godot processes on localhost mirror all 9 entries, then play Chapter 1 to the goal over UDP 24565 | `tools/run-online-test.sh` |

Set `GODOT=/path/to/godot` if Godot 4.7.2 isn't on your PATH as `godot`. All scripts refuse other versions. The test and export scripts work on Linux and macOS. Screenshot capture needs Linux (Xvfb + Mesa).

**Code map**
- `game/scripts/core/`: pure rules, each unit-tested: drawing state, motion curve, crayon limit, aim assist, input, palette, scoreboard.
- `game/scripts/game/`: players, shared moves (`moves/`), Chapter 1's drawings, tools and entities, zones, game state.
- `game/scripts/chapters/`: `registry.gd` (menu order and builders) and one folder per chapter and for the duels, each with a `build.gd` that lays the level out as data.
- `game/scripts/level/`: the level root, shared builder helpers, and Chapter 1 as data (`level_data.gd`).
- `game/scripts/net/`: LAN session, snapshots and the two-process online check.
- `game/scripts/render/`, `game/scripts/ui/`, `game/scripts/main.gd`: looks, cue markers, orbit cameras, character animation, HUD, split-screen and game flow.
- `game/tests/`: one file per area (57 files), including a start-to-goal playthrough for every chapter and duel driven only by simulated input.
