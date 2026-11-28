# 03 · Art Direction & Color

![Palette sheet](../design/palette-sheet.svg)

## 3D concept renders

First 3D blockouts, built in Blender from [`tools/blender/build_scenes.py`](../tools/blender/build_scenes.py). The colors come straight from `design/palettes.json`.

![Chapter 1: the caterpillar bridge in 3D](../design/renders/ch1_caterpillar_bridge.png)

*Chapter 1, the storyboard moment in 3D. Ollie (left) has just tooted the caterpillar frozen, and Wren crosses the lava canyon. Up in the sky, an **orange dotted outline** of a bird, with Wren's ▲ marker, shows the players their next cue. The goal flag waits on the far cliff. Note the scribble sun in sunglasses.*

![Character lineup](../design/renders/character_lineup.png)

*Character lineup. **Wren**: triangle body, pointy bangs, crayon in hand. **Ollie**: round body, curly hair, kazoo. **Sir Bonk**: bucket helmet and cardboard sword, with only his top half colored in.*

What the blockout already proves:
- **Crayon materials:** wax-stroke color variation on every surface, generated without image textures.
- **Ink outlines:** Blender Freestyle lines with wobble and pressure noise. In-engine, the same look comes from the outline shader (see the rendering table below).
- **Readability:** orange vs. blue players, a dotted "Wren's cue" outline and a ▲ marker all read at a glance, even in a busy crayon world.
- **Shape language:** you can tell the three characters apart by silhouette alone.

These are **blockouts**, not final art. Next steps are proper character sculpts, hand-painted or scanned crayon textures, and lighting passes per chapter.

## Art pillars

1. **Handmade, not hand-waved.** Every surface in Elsewhere looks like a kid made it by hand: wax buildup, tape wrinkles, pen pressure, eraser ghosts. We scan **real materials**, not procedural approximations.
2. **The medium is the age.** Each chapter's look is the medium Wren and Ollie used at that age, so the style changes are never random. They tell the story.
3. **Color is connection.** Saturation follows the friendship. The Blank removes color, and cooperating brings it back.
4. **Readable chaos.** Styles change a lot, but the **gameplay language never changes**: interactables, player colors, **whose tool works where**, and hazards read the same way in every chapter.

## Color script

This is the emotional arc as color (see the strip at the top of the palette sheet):

```
Saturation
 high │      ●1          ●3                 ●6
      │            ●2
      │                                          ●E
  mid │                        ●4
      │  ●P
  low │                                ●5
      └──────────────────────────────────────────────
         Attic Crayon Cardbd Comic Notebook Unfin. NewPage Morning
```

- **Prologue** is the most muted real-world scene. The adults' lives have lost color.
- **Chapter 1** is the most saturated moment in the game: crayon primaries, pure joy.
- **Chapters 2–3** stay bright but shift to warm earth tones and bold print.
- **Chapter 4** is the first big **dip**: night, cool blues, desk-lamp pools of light.
- **Chapter 5** is near-monochrome **pencil**. The only color is **non-photo blue** construction lines and whatever the players ink themselves.
- **Chapter 6** brings color back, but **softer and more mixed** (watercolor) than childhood. It's not a return, it's something new.
- **Epilogue** is the same attic as the Prologue, now in warm morning light. It's the clearest "before/after" in the game.

## Palettes

**Source of truth:** [`design/palettes.json`](../design/palettes.json) (design tokens the engine imports too). Summary:

### Core / brand
| Token | Name | Hex | Use |
|---|---|---|---|
| `paper` | Sketchbook Paper | `#F7F1E3` | Base paper, UI background |
| `graphite` | Graphite | `#2B2A2E` | Outlines, body text |
| `highlight` | Doodle Yellow | `#FFD23F` | Interactables (always with wobble outline) |
| `blank` | The Blank | `#E4E6EA` | Erased areas, antagonist |
| `blankShadow` | Blank Shadow | `#A9B1BD` | Blank edges, Eraser minions |

### Players
| Token | Name | Hex | Shape | Notes |
|---|---|---|---|---|
| `wren` | Wren Tangerine | `#FF8A3D` | ▲ triangle | Crayon orange |
| `ollie` | Ollie Ballpoint | `#2F5DA8` | ● circle | Ballpoint-pen blue |

**Color-blind check** (simulated ΔE, higher = easier to tell apart; ≥ 40 is comfortable):

| Pair | Normal | Protan | Deutan | Tritan | Verdict |
|---|---|---|---|---|---|
| Wren vs Ollie | 111 | 99 | 114 | 88 | ✅ Very safe |
| Wren vs Doodle Yellow | 43 | 32 | **18** | 39 | ⚠️ Close for deuteranopes, so the yellow is **never a solid fill**. It's always a dashed wobble outline + sparkle. |
| Ollie vs The Blank | 68 | 64 | 70 | 55 | ✅ Safe |
| Doodle Yellow vs Margin Red | 79 | 77 | 53 | 55 | ✅ Safe |

### Chapter palettes
| Chapter | Palette | Mood |
|---|---|---|
| **P · The Attic** | `#C9A66B` `#6E4F3A` `#8FA9B8` `#F2C77B` `#2C2433` | Dusty, rainy, one bare bulb |
| **1 · Crayon Country** | `#F8F1DE` `#6CBF3F` `#5BC0EB` `#FFCF2E` `#E63A35` `#7B4FB8` | Primaries, slightly "off" like real crayons |
| **2 · Cardboard Kingdom** | `#C9A46C` `#9A7448` `#D9D4C7` `#1F1D1D` `#FF5C9D` `#39C97A` | Kraft + marker + sticker pops |
| **3 · Panel Seas** | `#F1E6CC` `#00A3D9` `#E0338A` `#FFE347` `#161616` | CMYK print on newsprint |
| **4 · Notebook Nights** | `#1E2233` `#EAF0F2` `#86AEDC` `#2A3A9E` `#E25B66` `#FFC56E` | Night desk, ruled lines, red pen |
| **5 · The Unfinished** | `#EFEDE6` `#BDBBB6` `#77777A` `#2E2E30` `#8EC3EA` | Graphite + non-photo blue |
| **6 · A New Page** | `#FBF7EE` `#E9A1A6` `#9BBF9C` `#3E4F8C` `#D8A443` | Watercolor washes, gold leaf |
| **E · Morning** | `#F3E2C4` `#FFD9A0` `#9C6B48` `#A9D3EE` `#6B5560` | Sunbeams in the same attic |

## Readability rules

These hold in **every** chapter, whatever the style:

| Gameplay meaning | Visual language (always) |
|---|---|
| **Player 1 / Wren** | Tangerine + ▲ triangle marker, angular silhouette |
| **Player 2 / Ollie** | Ballpoint blue + ● circle marker, round silhouette |
| **Interactable** | Doodle-yellow **dashed wobbly outline** + sparkle glyph ✦ |
| **Wren's tool works here** | **Orange** marking + ▲, styled per chapter: dotted outline (Ch1), tape anchor (Ch2), POW bell (Ch3), inked line (Ch4), blue construction line (Ch5). Glows when she aims at it. |
| **Ollie's tool works here** | **Blue** marking + ●, styled per chapter: sleeping drawing with "Zzz" (Ch1), dashed "cut here" line (Ch2), bubble spot (Ch3), shadow target (Ch4), pencil sketch to ink (Ch5). Glows when he aims at it. |
| **Hazard** | **Scribble hatching** (angry zigzag fill) + cold Blank-gray or red-pen color |
| **The Blank** | Pure absence: flat paper-white, no outlines, eraser crumbs at the edges |

> Rule of thumb: **color + shape + motion.** Never rely on just one.

## Rendering approach (stylized / NPR)

| Technique | Where | Notes |
|---|---|---|
| **Toon ramp shading** (2–3 bands) | Everything | One ramp texture per chapter, set by the style profile |
| **Outlines** | Characters: inverted hull. World: screen-space depth/normal edges. | Width, color and jitter per chapter |
| **Line boil** | Hand-drawn chapters (1–5) | Outline noise re-seeded at **8–12 fps**, like hand-drawn animation. Has to be toggleable for motion sensitivity. |
| **Material textures** | Surfaces | **Triplanar / object-space** paper, crayon and cardboard textures. Avoid screen-space paper overlays, which cause the "shower door" effect. |
| **Stepped animation** | Kid-drawn chapters | Characters animate **on twos** (12 fps) in Ch1–5, smooth in the real world and Ch6. That's a subtle "age" cue. |
| **Halftone & print** | Ch3 | Screen-space halftone in shadow areas, CMYK misregistration on edges |
| **Paper lighting** | Ch4 | Real light pools from the desk lamp; paper translucency shows the other side of the page |
| **Construction lines** | Ch5 | Unfinished geometry is drawn as non-photo-blue wireframe sketch lines until it's inked |
| **Watercolor** | Ch6 | Edge darkening, pigment granulation, wet-edge bleeding |
| **Hand-drawn VFX** | All | Flipbook sprites (smoke curls, stars, dust) drawn frame by frame |
| **Blank effect** | All | Desaturation + detail removal driven by a world-space mask that players "paint back" |

**Technical key:** a single **StyleProfile** asset per chapter drives all of the above (ramp, outline settings, boil rate, textures, post-process, palette LUT). This means one shader set can produce seven looks, and styles can blend for transitions. See [Tech Stack](05-tech-stack.md#rendering-the-style-system).

## Characters

- **Shape language:** Wren is triangles (forward lean, sharp elbows, pointy bangs). Ollie is circles (round shoulders, soft hair, steady stance). The **silhouettes alone** should tell them apart at thumbnail size.
- **One base rig, many skins:** both characters share a base skeleton. Each chapter's avatar (crayon stick figure, cardboard armor, comic hero, ballpoint doodle, pencil sketch, watercolor) is a **mesh + material skin** on that rig, so animation is reused.
- **Faces:** simple, expressive, 2D-texture faces (swappable eye and mouth sheets). They're cheap, very readable and match the drawn look.
- **Sir Bonk:** half-colored crayon knight; the colored line moves down his body as the story goes on.

## Environments

- **Real-world kit (Attic):** a small, grounded kit with soft realistic lighting and a light painterly finish, so the jump into Elsewhere *pops*.
- **Elsewhere kits:** one modular kit per chapter, built from **scanned real materials**. Making the props is part of the art process: draw them in crayon, build them from cardboard, photocopy them.
- **Scale:** players are tiny compared with giant drawn objects, so the drawings feel huge (a crayon sun the size of a mountain).
- **Page edges:** every chapter is clearly "on paper". Spiral binding, torn edges and the gutter between pages show up as landmarks and boundaries.

## UI & typography

- **Menus are sketchbook pages.** Tabs are sticky notes, buttons are hand-drawn boxes and the cursor is a pencil.
- **HUD (minimal):** each player's **current tool** is a small hand-drawn icon on their side of the split, in their color, with pips for any limit (e.g. 2 crayon drawings, 3 speech bubbles, ink drops left).
- **Fonts** (all SIL Open Font License, free for commercial use):

| Role | Font | Why |
|---|---|---|
| Logo / titles | **Custom hand-lettered** (draw it!) | Brand identity |
| Headers / buttons | **Fredoka** | Rounded and friendly, readable at distance |
| Wren's in-world handwriting | **Patrick Hand** | Neat-ish confident print |
| Ollie's in-world handwriting | **Caveat** | Loose, warm, notebook script |
| Subtitles / body text | **Atkinson Hyperlegible** | Designed for low-vision readability |

- **Later:** turn Wren's and Ollie's handwriting into real custom fonts (written by our artists, converted with a handwriting-to-font tool) for authenticity.

## Reference & mood board starters

Collect into `/design/moodboard/` (once assets start coming in):
- Real childhood art: crayon drawings, cardboard forts, stapled zines, notebook margins
- Picture-book illustrators with handmade texture (collage, crayon, watercolor)
- Printed-comic artifacts: halftone, misregistration, Ben-Day dots
- Architectural sketch pages with non-photo-blue underdrawing
- Stop-motion papercraft films for lighting on paper and cardboard
