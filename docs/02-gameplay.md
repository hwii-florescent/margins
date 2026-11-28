# 02 · Gameplay & Co-op Design

## In plain words: what do you actually do?

![How the co-op works, step by step](../design/storyboard-balloon.svg)

It plays like a normal 3D platformer: both players run, jump and climb. On top of that, each player has **one special power**:

- **Player 1 (Wren) has a magic pen.** Hold a button and trace a shape with the stick or mouse. When you let go, the shape becomes a **real object** in the world. You don't need to draw well: the game recognizes rough shapes and cleans them up.
  - a line → a plank you can walk on
  - a circle → a ball / wheel / bubble
  - a zigzag → a spring
- **Player 2 (Ollie) has word stickers.** Pick a word and throw it onto anything. That thing **changes**:
  - `FLOAT` → it floats up
  - `BIG` → it becomes huge
  - `BOUNSY` → it becomes a trampoline
  - `HEAVY` → it becomes super heavy

**The trick:** each power is weak alone. Wren's drawings are just plain shapes, and Ollie's words need something to stick to. **Every puzzle needs one of each.** So the game is really the two players talking: *"Draw me a ball!" "Okay, now make it float!"*

More examples:

| Problem | Wren draws | Ollie writes | Result |
|---|---|---|---|
| A gap over lava | a circle | `FLOAT` | A balloon carries both across |
| A ledge too high | a zigzag | `BIG` | A giant spring launches them up |
| A door that opens with a pressure plate | a circle | `HEAVY` | A heavy ball rolls on and holds the plate down |
| A river too deep to wade | a line (a plank) | `FLOAT` | A raft they ride downstream together |
| Same high ledge, different idea | a line (a ramp) | `BOUNSY` | A bouncy ramp. Many puzzles have several answers. |

---

## The core loop: Draw → Write → Go

```
   WREN draws a shape  ──►  OLLIE writes what it is  ──►  BOTH use it to get through
        (form)                    (meaning)                     (together)
          ▲                                                         │
          └──────────── the world reacts, a new problem appears ◄───┘
```

**Example:** a gap too wide to jump.
- Wren draws a **line** across it, which makes a wobbly plank. It's too weak to hold anyone.
- Ollie stamps `HEAVY` on a boulder and `BOUNSY` on the plank. Now it's a springboard.
- *Or* Wren draws a **loop** and Ollie writes `FLOAT`, and they ride the balloon over.
- *Or* Ollie writes `BIG` on Wren, and she steps across while Ollie rides on her shoulder.

All three work. **That's the point** (Pillar 2: *Make, don't just solve*).

## Shared moveset (both characters)
- Run, jump, double jump, **paper glide** (hold jump)
- Grab / carry / throw, **pull together** (two-person objects)
- Revive partner (if you get "erased," your partner redraws you in a few seconds; no game-over screens)
- **Ping**: point at something to highlight it on your partner's screen (which matters a lot online)

## Character tools

### Wren: The Pen *(form)*
- Aim at any **drawable surface** (paper-textured; clearly readable in the art) and trace a stroke.
- Strokes are **recognized** and turned into objects:

| Stroke | Becomes | Notes |
|---|---|---|
| Straight line | Plank / bridge / wall | Length limited by ink |
| Loop / circle | Wheel, bubble, ring, hoop | Closed shapes can be filled |
| Zigzag | Spring / lightning bolt | Short and powerful |
| Arc | Ramp / umbrella / shield | Direction matters |
| Squiggle | Rope / vine | Physics-simulated; can be tied off |

- **Ink meter**: a small budget, refilled from ink pots and by erasing old strokes. It caps how many strokes are on screen at once (for performance and readability).
- Strokes **fade** after a while unless Ollie writes `STAY` on them (late-game word).

### Ollie: The Words *(meaning)*
- Collect **word tiles** across the world. Vocabulary *is* progression.
- Throw or stamp a word onto **anything**: Wren's drawings, the world, enemies, or players.
- Up to **3 active words** at once. A 4th replaces the oldest one.
- Words have kid spellings and kid logic, and they **combine**:

| Word | Effect | Fun combo |
|---|---|---|
| `BIG` / `SMALL` | Scale ×3 / ×⅓ | `SMALL` on Wren → she fits through a mouse hole |
| `BOUNSY` | Elastic surface | Bouncy plank = springboard |
| `HEAVY` | Mass ×10, falls fast | Heavy partner holds a pressure plate |
| `FLOAT` | Rises slowly | Loop + FLOAT = balloon |
| `HOT` / `COLD` | Melts / freezes | `COLD` lava on a non-Tuesday... |
| `STICKY` | Things stick to it | Sticky wheel climbs walls |
| `ASLEEP` | Disables enemy/machine | Sleeping guard becomes a platform |
| `BACKWARDS` | Reverses motion | Backwards waterfall = elevator |
| `STAY` | Freezes in place, stops fading | Make a drawing permanent |

> **Design rule:** every word must work on at least 3 kinds of target, and every stroke must take at least 4 words in an interesting way. If a word or stroke only works in its scripted puzzle, cut it.

## Per-chapter tool twists

Each chapter **keeps the core verbs** (Wren = form, Ollie = meaning) but **reskins and changes** them. That gives players "a new toy every page" without having to learn from scratch.

| Chapter | Wren's tool | Ollie's tool | Signature set piece | Genre flavor |
|---|---|---|---|---|
| **P · Attic** | — (hands) | — (hands) | Carrying boxes, the ladder | Physical co-op tutorial |
| **1 · Crayon Country** | Crayon strokes (basic set) | Word tiles: `BIG` `SMALL` `BOUNSY` | Crayon rocket ride | 3D platformer |
| **2 · Cardboard Kingdom** | **Tape gun**: connect, hinge, build contraptions | **Stickers**: `ON` `LOCKED` `GO` and arrows | Castle siege, inside/outside swap; marble run | Asymmetric / physics builder |
| **3 · Panel Seas** | **SFX drawing**: `WHAM!` `ZZZ` `SPLOOSH` | **Captions**: *Meanwhile...* *Later...* *Suddenly!* | Pirate-ship battle across comic panels | Side-scroller / brawler |
| **4 · Notebook Nights** | **Clicky ballpoint**: grid-snapped lines that toggle on/off | **Margin notes**: `→` `×2` `?` | Two sides of one page; Red Pen stealth | Split puzzle / stealth |
| **5 · The Unfinished** | **SWAP**: Wren gets words | **SWAP**: Ollie gets the pen | Inking the construction-line world; Blank chase | Hardest puzzles / chase |
| **6 · A New Page** | **Shared Brush** (steer) | **Shared Brush** (choose what it becomes) | Building the final area from players' own creations | Creative finale |

## Asymmetry principles
- **Interdependent:** a role never finishes a beat alone.
- **Equal:** both roles get the same amount of spotlight, cool moments and agency. We'll check this in playtests ("who felt like the sidekick?").
- **Swappable:** in Chapter 2 and Chapter 5 we swap roles so each player *feels* the other's side. This is the empathy mechanic.
- **Character choice:** players pick Wren or Ollie at the start. Some players love drawing and some love wordplay, so let them self-select.

## Camera & screen
- **Default:** vertical split-screen, always on. Each player always sees what the other sees, which is key for talking to each other.
- **Shared camera:** for side-scrolling comic sections (Ch3) and big set pieces, where the split smoothly merges.
- **Online:** same split layout; you see your partner's view live. This builds trust ("I see what you see").
- Authored camera rails for set pieces, free third-person camera for exploration.

## Encounters
- **Puzzle rooms:** the backbone. Each room is a short, self-contained co-op problem with several solutions.
- **Combat-lite:** kid-drawn enemies (Erasers, Smudges, Shavings). The tools double as weapons (`WHAM!`, `ASLEEP`, a `HEAVY` rock dropped from a loop). Combat should be light and expressive, not a skill wall.
- **Set pieces:** at least one per chapter, a genre break that changes how you play (rocket ride, marble run, ship battle, stealth, chase).
- **Bosses = feelings:** each boss is resolved with that chapter's tools in a way that matches its emotional beat (comfort, rescue, theater, correction, confession).

## Doodle Duels (competitive mini-games)
Hidden in every chapter. They're based on **real playground and paper games** and played against each other. A **running scoreboard** ("WREN 12 — OLLIE 11") lasts for the whole game and comes back in the epilogue.

| Chapter | Duels |
|---|---|
| 1 | Hopscotch race, giant tic-tac-toe |
| 2 | Bottle-cap flicking, paper airplane race |
| 3 | Paper football, rock-paper-scissors standoff |
| 4 | Dots & boxes arena, hangman (with story words) |
| 5 | Paper fortune teller (it tells uncomfortable fortunes) |
| 6 | Draw-off: both draw the same prompt, and Sir Bonk judges (badly) |

## Progression & meta
- **Linear chapters**, with semi-open hub areas between puzzle runs.
- **Lost Pages** (collectibles): memory vignettes and backstory reveals.
- **Vocabulary book:** every word Ollie has collected, with kid-drawn illustrations.
- **Chapter select** after finishing; every Doodle Duel unlocked in a menu.
- **Free Page mode** (post-game): a creative sandbox with every stroke and word. You can share screenshots and dioramas. This could be a long-tail feature.

## Accessibility & assist
Two-player games are only as good as the **less experienced player's** experience.

- **Drawing assist:** shape snapping and stencils (pick a shape, place its start and end points). Required for gamepad users, optional for mouse.
- **Words assist:** an auto-aim cone and a highlight on valid targets.
- **Per-player difficulty:** each player can turn on assists separately (more ink, slower hazards, extra glide).
- **Skip a puzzle:** both players have to agree, after a few failed attempts.
- **Color:** player identity never relies on color alone. Every role and hazard also has its own **shape, pattern or icon** (see [Art Direction](03-art-direction.md#readability-rules)).
- **Subtitles** with speaker colors and names, resizable, with a background option.
- **Full remapping**, hold/toggle options, and motion-reduction (line boil, screen shake, chromatic effects).
- **Online:** the ping system plus quick-chat stickers for players who aren't on voice.

## Input
- **Controller-first** design (couch co-op is the hero use case).
- **Mouse & keyboard** fully supported. Drawing with a mouse is a delight, so make sure it doesn't become an unfair advantage in duels.
- **Mixed local input:** one player on gamepad, the other on M+K.
- **Steam Deck:** touchscreen drawing as a bonus.

## Key design risks (prototype these first)
1. **Is drawing with a gamepad fun?** This is the biggest risk. Prototype stroke stencils, the snapping recognizer and a slow-mo aiming mode in week one.
2. **Do words feel systemic or scripted?** Build 5 words × 5 targets in a gray box and see if players come up with combos we didn't plan.
3. **Readability:** can players tell what's drawable, what takes words, and what's a hazard, in **every** art style?
4. **Balance of agency:** does one role feel like the "real" player? Test with swapped pairs.
5. **Online physics:** drawn objects with physics have to feel the same on both screens.
