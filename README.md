# THE MARGINS *(working title)*

> **Two hands, one drawing.**
> A story-driven, **3D** two-player co-op adventure about two childhood best friends who fall into the hand-drawn world they invented as kids, and find it being erased page by page by the silence that grew between them.

This repo is the **pre-production brainstorm** for an original co-op game. Full 3D, couch co-op and online. Every chapter hands each player a new tool. The game is about *making things together*, both in its story and in what you do with your hands.

It is inspired by the *feeling* of modern co-op story games: one couch, two controllers, a story that only works with two people, and mechanics that keep changing. The story, characters, world and mechanics are our own.

![Palette sheet](design/palette-sheet.svg)

---

## The pitch in 30 seconds

**Wren** (the artist who left) and **Ollie** (the storyteller who stayed) were inseparable as kids. Together they filled a sketchbook with a world called **Elsewhere**. Now 32, they haven't really talked in years. On a rainy night they're clearing out Ollie's family attic before the house is sold. They find the sketchbook, have an argument, spill some ink, and get pulled inside.

Elsewhere is fading. A white nothing called **the Blank** is eating every page they stopped adding to. To get home, they have to travel back through the world in the order they drew it: crayon, then cardboard, then comics, notebook doodles and unfinished pencil. Each page is a different age of their friendship, a different art style and a different way to play.

- **Each chapter, each player gets one tool** taken from their childhood: a crayon and a kazoo, a tape gun and scissors, comic POW! gloves and speech bubbles...
- **The world shows whose tool works where.** Orange markings are for Wren, blue for Ollie. You almost always know *what* to do.
- **The fun is doing it together.** Wren colors in a dotted caterpillar, Ollie's kazoo wakes it up, and he toots again at *just* the right moment to freeze it into a bridge.

![How the co-op works](design/storyboard-ch1.svg)

**The same moment in 3D** (a Blender blockout using the real palette, crayon materials and hand-drawn ink outlines):

![Chapter 1 caterpillar bridge, 3D concept render](design/renders/ch1_caterpillar_bridge.png)

![Character lineup: Wren, Ollie and Sir Bonk](design/renders/character_lineup.png)

---

## Play the gray-box game

The whole game is playable as a gray box (Godot 4.7.2): the **Prologue**, **Chapters 1–6** with every chapter's tool pair, and two **Doodle Duels** (giant tic-tac-toe and a hopscotch race, with a saved scoreboard). Pick any of them from the chapter select. Chapter 1 is complete, with five rooms, the crayon rocket and the Scribble Beast. Everyone can dash, carry and throw, hold ladders, revive a downed partner and ping. Play split-screen on one couch with gamepads first, or over **LAN online** (host and join from the title).

![Prototype: Room 1 caterpillar bridge](design/renders/prototype/04-room1-bridge.png)

- **Quickest:** open `game/project.godot` in Godot 4.7.2 and press F5.
- **Browser or Mac builds:** `tools/export-builds.sh`, then follow [08 · Prototype](docs/08-prototype.md#how-to-play). Online play isn't available in the browser.
- **Controls, rooms and tuning:** [08 · Prototype](docs/08-prototype.md#controls).
- **Tests:** `tools/run-godot-tests.sh` (all 57 test files, including a start-to-goal playthrough of every chapter and duel driven by simulated controller input). `tools/run-online-test.sh` runs two Godot processes over LAN: every chapter and duel must mirror on the joining side, then the pause menu is driven from both machines and Chapter 1 is played to the goal.

## Docs

| # | Doc | What's in it |
|---|-----|--------------|
| 00 | [Vision & Pillars](docs/00-vision.md) | Elevator pitch, design pillars, comparable titles, what makes us different |
| 01 | [Story & Characters](docs/01-story.md) | Themes, cast, chapter-by-chapter story beats, ending, alternative concepts |
| 02 | [Gameplay & Co-op Design](docs/02-gameplay.md) | **Start here for gameplay:** tool pairs per chapter, challenge types, controls, Doodle Duels |
| 03 | [Art Direction & Color](docs/03-art-direction.md) | Color script, palettes, rendering approach, shape language, typography, UI |
| 04 | [Audio & Music](docs/04-audio.md) | Duet score concept, adaptive music, foley |
| 05 | [Engine & Tech Stack](docs/05-tech-stack.md) | Engine comparison and recommendation, networking, architecture, the tool "design package" |
| 06 | [Roadmap](docs/06-roadmap.md) | Phases, prototype goals, vertical slice definition, team, scope levers |
| 07 | [Open Questions](docs/07-open-questions.md) | **Decisions we need to make next** |
| 08 | [Prototype](docs/08-prototype.md) | **How to play the gray-box game**: controls, online, every chapter's rooms and tuning, duels, playtest script |

Design tokens (colors) live in [`design/palettes.json`](design/palettes.json). Regenerate the palette sheet with:

```bash
python3 tools/build_palette_sheet.py
```

The 3D concept scenes are built by a script, so they can be tweaked and rebuilt any time. Open the `.blend` files in [`art-source/blender/`](art-source/blender/) with Blender, or rebuild and re-render them:

```bash
python3 -m venv .venv-blender && .venv-blender/bin/pip install bpy
.venv-blender/bin/python tools/blender/build_scenes.py --scene ch1      # caterpillar bridge
.venv-blender/bin/python tools/blender/build_scenes.py --scene lineup   # Wren, Ollie, Sir Bonk
```

## Status

🟢 **Gray-box stage.** The engine (Godot 4.7.2) is decided, and the whole game is playable as a gray box: the Prologue, Chapters 1–6, two Doodle Duels, local split-screen and LAN online. Art, audio, story scenes, and set pieces and bosses after Chapter 1 are still to come; most design beyond the gray box is still a proposal with a recommendation. Next: playtest with 8–10 pairs ([playtest script](docs/08-prototype.md#playtest-script)), then see [Open Questions](docs/07-open-questions.md).
