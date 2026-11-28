# 04 · Audio & Music

## Concept: a duet score

The soundtrack is a **duet**. Each character has a lead instrument, and the main theme, **"Two Hands"**, is a simple melody split between them as call and response.

| Character | Lead instrument | Why |
|---|---|---|
| **Wren** | Piano | Precise, quick. She had lessons as a kid, and quit. |
| **Ollie** | Acoustic guitar | Warm, steady. It's his dad's old guitar. |

- **Apart:** when the players are far apart, each one's instrument plays alone. The music feels thin and searching.
- **Together:** when they're close or doing a combo action, the two parts **harmonize**.
- **The Blank:** when it's nearby, it **removes** instruments, leaving silence, tape hiss and reverse decays. Absence is the scary sound.

## Adaptive music (implementation idea)

Middleware parameters that drive the music in real time:

| Parameter | Drives |
|---|---|
| `playerDistance` | Solo ↔ duet layering |
| `blankProximity` | Strips out instruments, adds hiss and filtering |
| `comboMoment` | Stinger when the two tools combine (e.g. Ollie freezes Wren's caterpillar into a bridge) |
| `tension` | Exploration ↔ action intensity layers |
| `chapterStyle` | Which orchestration of the theme is playing |

## The theme, re-orchestrated per chapter

Each chapter plays "Two Hands" **in the musical language of that age**:

| Chapter | Orchestration |
|---|---|
| **P · Attic** | Rain, an out-of-tune upright piano, a few guitar notes that never quite meet |
| **1 · Crayon Country** | Toy piano, school recorder, kazoo, glockenspiel, hand claps |
| **2 · Cardboard Kingdom** | Found percussion: cardboard-box drums, rubber bands, bottle caps, whistling |
| **3 · Panel Seas** | Swashbuckling brass, sea-shanty pastiche, cartoon timpani hits |
| **4 · Notebook Nights** | Lo-fi bedroom indie: muted guitar, cheap drum machine, cassette wobble |
| **5 · The Unfinished** | Solo piano and solo guitar, never together. Reversed reverbs, tape hiss. |
| **6 · A New Page** | Full warm ensemble (strings, woodwinds), with piano and guitar finally in harmony |
| **E · Morning** | The simple duet again, unadorned, just the two of them |

**Doodle Duels** get their own bouncy, competitive, game-show-like cue that re-themes per chapter.

## Sound design & foley

- **Record real materials.** Crayon on paper, tape screech, cardboard thumps, pen clicks, pencil scratches, page turns, eraser rubs. They're cheap to record and authentic.
- **Every tool has a signature sound** you can recognize without looking: crayon scratch, kazoo toot, tape screech, scissor snip, comic POW!, bubble pop, pen click, lamp buzz, pencil scratch, ink drip. In co-op, hearing what your partner is doing is half the timing.
- **Ollie's kazoo plays in key** with the chapter's music, so every toot adds to the score.
- **The Blank** is a soft eraser rub with no reverb tail, like the sound being *removed* from the world.

## Voice

- **Full VO for Wren and Ollie** (adult). The banter is the soul of the game, so cast for chemistry: **record the two leads together** in the same room when possible.
- **Kid voices** for memories and Lost Pages (child actors, short sessions).
- **Sir Bonk:** big, theatrical, slightly too loud.
- **Efforts & barks:** jump, land, hurt, a "nice!" combo celebration and teasing lines for Doodle Duels.

## Tools

| Need | Tool | Notes |
|---|---|---|
| DAW | **Reaper** | Cheap, powerful, scriptable |
| Adaptive middleware | **FMOD Studio** | Free indie tier (check current terms); a Godot integration exists |
| Alternative | Engine's native audio buses | Fine for the prototype; move to FMOD for the vertical slice |
| Field recording | Any decent handheld recorder | Foley sessions at the kitchen table |
