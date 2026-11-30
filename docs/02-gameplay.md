# 02 · Gameplay & Co-op Design

## In plain words

![How the co-op works: Chapter 1](../design/storyboard-ch1.svg)

**THE MARGINS is a full 3D, third-person co-op platformer.** Both players run, jump, climb and glide through big 3D worlds made of drawings.

In each chapter, **each player gets one tool** with one clear job. The tools come from the kids' real childhood: a crayon, a kazoo, a tape gun, scissors, a clicky pen. **The world always shows whose tool works where:** orange markings are for Wren, blue markings are for Ollie.

So players almost always **know what to do**. The challenge and the fun are in **doing it together**: timing, teamwork, deciding who goes first, and saving each other at the last second. It's the same feeling as Overcooked or Unravel: the goal is obvious, and pulling it off as a team is the game.

New chapter → new pair of tools → a new way to play together.

## Co-op design rules

1. **One tool each.** One button to use it, one to aim. No menus, no vocabulary, no freeform drawing.
2. **Always know the goal.** Every area opens with a short camera shot of where you're going: a flag, a door, Sir Bonk waving.
3. **Always know whose job it is.** Anything a tool works on carries that player's color **and** shape: orange ▲ for Wren, blue ● for Ollie.
4. **The challenge is doing it, not guessing it.** Difficulty comes from timing, coordination and pressure, never from a hidden solution.
5. **Teach → test → twist → combine.** Every tool is first shown safely, then tested, then twisted, then combined with the partner's tool, and finally used at speed in a set piece.
6. **Neither player is the sidekick.** Both tools get equal spotlight. We check this in every playtest ("who felt like the helper?").
7. **The tools tell the story.** When the friends drift apart, the level splits them. When they understand each other, they swap tools. At the end, they share one.

## Challenge types

The building blocks every chapter mixes, using that chapter's tools:

| Type | What it feels like | Example (Chapter 1) |
|---|---|---|
| **Sequence** | "You first, then me." | Wren colors in a drawing, *then* Ollie wakes it |
| **Timing** | "Now... NOW!" | Ollie freezes the moving caterpillar exactly when it spans the gap |
| **Hold & go** | One holds something steady while the other moves | Ollie keeps a drawing frozen while Wren crosses, then they swap |
| **Juggle** | A tool has a limit, so players must plan | Wren can only keep 2 drawings colored, so she recolors ahead as they go |
| **Protect** | One works while the other keeps them safe | Wren colors in a bridge while Ollie wakes a bird to carry away Erasers |
| **Split up** | Separate paths, helping each other across them | Each player on their own track, opening the way for the other |
| **Chase / set piece** | Everything at speed, under pressure | The crayon rocket ride; the Blank chasing them in Chapter 5 |

## Shared moveset (both characters)

- Run, jump, double jump, **paper glide** (hold jump)
- Grab, carry, throw; **push and pull together** for heavy objects
- **Revive**: if you fall or get erased, your partner redraws you in a few seconds. No game-over screens.
- **Ping**: point at something to highlight it on your partner's screen (essential online)

### Controls (gamepad)
| Input | Action |
|---|---|
| Left stick / right stick | Move / camera |
| A | Jump (hold to glide) |
| B | Dash |
| X | Grab / interact |
| **LT** | **Aim tool** (over-the-shoulder view) |
| **RT** | **Use tool** |
| RB | Ping |

Mouse & keyboard is fully supported: aim with the mouse and use the tool with left click.

> The [gray-box game](08-prototype.md#controls) uses automatic aim (no LT yet). RT is the tool and RB is ping, the right stick turns each player's orbit camera, and movement follows that camera. There's a keyboard fallback for two players on one keyboard, and the mouse turns Wren's camera.

---

## The tools, chapter by chapter

| Chapter | Wren's tool 🟠 | Ollie's tool 🔵 | How they combine |
|---|---|---|---|
| **P · The Attic** | Hands | Hands | Carry boxes together, hold the ladder, hold the flashlight |
| **1 · Crayon Country** | **Crayon**: color in dotted outlines to make them real | **Kazoo**: wake drawings up so they move; toot again to freeze them | She makes it, he brings it to life |
| **2 · Cardboard Kingdom** | **Tape Gun**: shoot two anchor points to stretch tape between them | **Scissors**: cut along "cut here" lines; snip ropes and tape | He cuts things loose, she fixes them in place |
| **3 · The Panel Seas** | **POW! Gloves**: charged punch that launches things with a comic shockwave | **Speech Bubbles**: shout to make floating bubble platforms | He makes platforms, she launches them (with him on board) |
| **4 · Notebook Nights** | **Clicky Pen**: click to switch all inked objects solid ↔ see-through | **Desk Lamp**: a beam whose shadows become solid surfaces | Ink on = it blocks light and casts a shadow; ink off = light passes through |
| **5 · The Unfinished** | **Pencil** → *(swap)* → **Ink** | **Ink** → *(swap)* → **Pencil** | Pencil makes things for a few seconds; ink makes them permanent |
| **6 · A New Page** | **The Shared Brush** (one steers) | **The Shared Brush** (one paints) | One tool, two players |

### Prologue: The Attic *(hands only)*
The tutorial teaches the shared moveset through everyday teamwork: carrying a heavy trunk together, one holding the ladder while the other climbs, one holding the flashlight during the blackout while the other searches. These are ordinary actions with awkward small talk while you do them.

### Chapter 1: Crayon Country, *Crayon + Kazoo*
- **🟠 Crayon (Wren):** aim at an **orange dotted outline** and hold RT. It fills in with crayon and becomes a real object. She can keep **2 drawings** colored at once. Coloring a third makes the oldest fade back to dots.
- **🔵 Kazoo (Ollie):** toot at a colored-in drawing to **wake it up**. Every drawing does one obvious thing: caterpillars stretch out, birds fly a loop, clouds rain, suns rise. Toot again to **freeze** it in place.
- **Why it works:** dotted outline = Wren's cue. Sleeping drawing (with "Zzz") = Ollie's cue. Neither can do anything alone.
- **Example challenges:**
  - **Caterpillar bridge** (storyboard above): color it, wake it, freeze it when it spans the gap.
  - **Bird elevator:** Wren colors a bird and Ollie wakes it. Both ride it up, and Ollie freezes it at the top so they can jump off.
  - **Rain garden:** Wren colors a cloud and Ollie wakes it. Its rain grows crayon flowers into steps.
  - **Two-drawing juggle:** a long lava field with 3 outlines but only 2 drawings allowed. Wren has to recolor ahead while Ollie keeps the current bridge frozen.
- **Set piece:** the crayon rocket. Wren colors in missing rocket parts mid-flight while Ollie wakes the boosters at each ring.
- **Boss: the Scribble Beast** (afraid of the dark). Wren colors in lamps around the arena and Ollie wakes them up to shine. The beast keeps knocking them over, until the final giant nightlight calms it.

### Chapter 2: The Cardboard Kingdom, *Tape Gun + Scissors*
- **🟠 Tape Gun (Wren):** shoot an orange **tape anchor**, then a second one, and a strip of tape stretches between them. Level means a tightrope. Sloped means a zipline. Around an object means a strap that holds it in place. Max 2 strips.
- **🔵 Scissors (Ollie):** cut along **blue dashed "cut here" lines**. Cardboard flaps fold out as ramps, doors and hatches. He also cuts ropes and tape (including Wren's).
- **Example challenges:**
  - **Flap bridge:** Ollie cuts a cardboard flap loose and it swings down. Wren tapes it level so it becomes a bridge.
  - **Counterweight lift:** Wren stands on a platform and Ollie snips the counterweight rope, so she shoots up. Then she tapes a zipline back down for him.
  - **Zipline relay:** Wren tapes ziplines ahead while Ollie cuts open the cardboard walls blocking the route.
- **Set pieces:** the **castle siege**. One player is inside cutting the drawbridge ropes and the other is outside taping their way up the walls, then they swap. Then a **marble run**: one rides a bottle-cap cart while the other cuts gates open and tapes ramps ahead of it.
- **Boss: Garbage Day.** Wren tapes the truck's wheels while Ollie cuts the cables of its crane arm.

### Chapter 3: The Panel Seas, *POW! Gloves + Speech Bubbles*
- **🟠 POW! Gloves (Wren):** charge and punch. A comic-style "POW!" shockwave launches objects and enemies in a straight line and rings big comic bells (switches).
- **🔵 Speech Bubbles (Ollie):** shout to make a **speech-bubble platform** in front of him. It drifts slowly upward and pops after a few seconds. Max 3.
- **The world:** a giant 3D comic page. Panels are rooms, and the white gutters between them are paths.
- **Example challenges:**
  - **Bubble ferry:** Ollie hops on his own bubble and Wren POWs it sideways, so it shoots across the gap with him aboard.
  - **Bubble stairs:** Ollie stacks bubbles as steps so Wren can reach a high bell before they pop.
  - **Return to sender:** Ollie catches a cannonball in a bubble and Wren POWs it back at the pirate ship.
- **Set piece:** a ship-to-ship battle across comic panels.
- **Boss: Captain Inkbeard.**

### Chapter 4: Notebook Nights, *Clicky Pen + Desk Lamp*
- **🟠 Clicky Pen (Wren):** click to switch **every orange-inked object nearby** between solid and see-through. It's one button that changes the level for both players: *"Ready? ...Click!"*
- **🔵 Desk Lamp (Ollie):** aim a beam of light. Any object in the beam casts a **solid shadow** on the paper walls and floor that players can walk on. It also reveals invisible-ink paths.
- **Example challenges:**
  - **Shadow stairs:** Ollie shines the lamp through a row of pencils so their shadows form stairs on the wall for Wren.
  - **Light gate:** an inked wall blocks the beam. Wren clicks it see-through so the light passes, then clicks it solid at just the right moment to drop a shadow bridge under Ollie.
  - **Rhythm crossing:** Wren clicks platforms on and off to a beat while Ollie crosses.
- **The split:** in the second half, the friends end up on **opposite sides of the same page**. Ollie's lamp shines *through* the paper and its shadows appear on Wren's side. They can only help each other through the page. This is the drifting-apart chapter, told through the controls.
- **Stealth:** hide from **the Red Pen** in shadows.

### Chapter 5: The Unfinished, *Pencil + Ink (then swap)*
- **🟠 Pencil (Wren, first half):** trace a **blue construction line** and it becomes a solid pencil sketch for a few seconds, then fades.
- **🔵 Ink (Ollie, first half):** ink a penciled object while it's still there and it becomes **permanent**. Ink is limited, so choose wisely.
- **The swap (story moment):** halfway through, they trade tools. Wren, who always leaves, now holds the ink and has to *commit*. Ollie, who always holds on, now holds the pencil and has to make things that *don't last*.
- **Example challenges:** pencil-and-ink bridges while the **Blank chases them**. One sketches the way ahead, and the other decides which steps are worth inking.
- **Boss: the Seventeens.** It ends with both players inking the last line together.

### Chapter 6: A New Page, *The Shared Brush*
- They ride a **giant paintbrush** through the blank, white world. **One steers, one paints** (aim and shoot color at blank shapes to bring them back). They swap seats halfway.
- **Goal:** paint the world back into color. It's simple, joyful and spectacular.
- The final stroke needs **both players holding RT together**.

---

## Camera & screen
- **Full 3D, third-person**, with a free camera for exploring and authored cameras for set pieces.
- **Default:** vertical split-screen. Each player always sees what the other sees, which matters a lot for timing.
- **Shared screen:** for set pieces and boss arenas, the two halves merge into one camera.
- **Online:** the same split layout, with your partner's view live on your screen.

## Bosses = feelings
Each boss is beaten with that chapter's two tools, in a way that matches the emotional beat: comforting, rescuing, a theatrical showdown, "correcting the corrector", and finally a confession.

## Doodle Duels (competitive mini-games)
Hidden in every chapter and based on real playground and paper games, played **against each other**. A **running scoreboard** ("WREN 12 vs. OLLIE 11") lasts for the whole game and comes back in the epilogue.

| Chapter | Duels |
|---|---|
| 1 | Hopscotch race, giant tic-tac-toe |
| 2 | Bottle-cap flicking, paper airplane race |
| 3 | Paper football, rock-paper-scissors standoff |
| 4 | Dots & boxes arena, pen-click quick-draw |
| 5 | Paper fortune teller (it tells uncomfortable fortunes) |
| 6 | Paint-off: who colors more of the arena |

## Progression & meta
- **Linear chapters**, with small hub areas to explore between challenges.
- **Lost Pages** (collectibles): memory vignettes and backstory.
- **Chapter select** after finishing, plus every Doodle Duel unlocked in a menu.
- **Free Page mode** (post-game): a playground with **every tool from every chapter**, for messing around together.

## Accessibility & assist
Two-player games are only as good as the **less experienced player's** experience.
- **Aim assist** for all tools; generous timing windows (adjustable).
- **Per-player assists** (each player sets their own): slower moving drawings, longer-lasting bubbles and pencil lines, extra glide.
- **Skip a challenge:** both players have to agree, after a few failed attempts.
- **Color:** never color alone. Wren's markings are also ▲ triangles and Ollie's are ● circles.
- **Subtitles** with speaker colors and names, resizable, with a background option.
- **Full remapping**, hold/toggle options, and motion reduction (line boil, screen shake).
- **Online:** ping plus quick-chat stickers for players not on voice.

## Key design risks (prototype these first)
1. **Do the tool pairs feel equal?** Make sure neither tool is the "boring" one. For example, the kazoo has to feel as fun as the crayon.
2. **Is it readable in every art style?** The orange and blue markings must pop in crayon, cardboard, comic, notebook and pencil worlds.
3. **Is it fresh enough?** Every chapter's pair must feel new, and different from tools players have seen in other co-op games.
4. **Online timing:** "freeze it NOW" moments have to feel fair even with network lag (give generous windows, and let the host resolve close calls in the players' favor).
