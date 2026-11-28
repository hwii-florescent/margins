# 06 · Roadmap

Durations assume a **small team (2–4 people)** and are only rough. Every phase ends with a **gate**: a question we have to answer "yes" to before going on.

## Phase 0: Paper prototype & tech spikes *(2–4 weeks)*
It fits the theme: **prototype it on actual paper first.**

- **Tabletop prototype** of the draw + write loop. One person sketches shapes on a grid map, the other places word cards, and a third person "runs the physics" (that's you, Sir Bonk). It's a quick way to find fun combos and broken words.
- **Engine tech spikes** (see [Tech Stack](05-tech-stack.md#one-week-tech-spike-gono-go)): draw → collidable mesh, two-device input + online sync, runtime style swap.
- **Story:** lock the beat sheet; write the Prologue + Chapter 1 script draft.
- **Art:** first scan library (crayon, paper, cardboard); style-frame paintings for Ch1 and Ch4.
- 🚪 **Gate:** *Do people grin when they make a combo on paper? Does the engine pass all three spikes?*

## Phase 1: Core mechanic prototype *(6–8 weeks)*
Gray-box only, no final art.

- Both characters: movement, glide, carry, revive, ping.
- **Pen:** 5 strokes (line, loop, zigzag, arc, squiggle) with gamepad assist + mouse.
- **Words:** 6 words (`BIG`, `SMALL`, `BOUNSY`, `HEAVY`, `FLOAT`, `ASLEEP`) × 6 target types.
- **8–10 puzzle rooms**, each with at least 2 intended solutions.
- Local split-screen. Basic online over LAN.
- One Doodle Duel (tic-tac-toe).
- **Playtest with 8–10 pairs** (mixed experience: one gamer + one non-gamer per pair).
- 🚪 **Gate:** *Is making things together fun for both players? Do pairs find solutions we didn't plan? Does neither player feel like a sidekick?*

## Phase 2: Vertical slice *(3–4 months)*
**The first ~20 minutes at shippable quality:** Prologue + first half of Chapter 1.

- Final art direction for the real world + Crayon Country (StyleProfile system working).
- Wren and Ollie final designs (real-world + crayon skins), Sir Bonk.
- Online co-op over Steam (invite flow, host migration not required).
- "Two Hands" theme: Attic + Crayon versions; adaptive duet layering.
- Temp VO for the leads (or the real cast, if budget allows).
- Accessibility basics: remapping, subtitles, drawing assist, color-safe markers.
- 🚪 **Gate:** *Would a stranger wishlist this after a 2-minute trailer of the slice? Is it good enough to pitch to publishers or crowdfunding?*

## Phase 3: Production *(12–24 months, depends on team and scope)*
- Chapters 1 → 6 + Epilogue, built **in order** (story and mechanics escalate together).
- Per chapter: kit + StyleProfile → tool twist → puzzle rooms → set piece → boss → duels → Lost Pages.
- Monthly co-op playtests; Steam Playtest from mid-production.
- **Steam page + wishlist campaign** goes up once the slice trailer exists.
- **Steam Next Fest demo** (Prologue + Ch1 opening).

## Phase 4: Alpha → Beta → Launch *(4–6 months)*
- **Alpha:** everything playable start to finish, placeholders allowed.
- **Beta:** content complete; bug fixing, performance (Steam Deck target: stable 30 fps at minimum, ideally 60), localization, Buddy Pass flow.
- **Launch** on Steam (PC + Deck). Consoles via a porting partner afterwards.
- Post-launch: Free Page mode updates, community creations showcase.

---

## Vertical slice: definition of done
- [ ] 20 minutes playable start to finish, couch **and** online
- [ ] 2 tools × 3+ words × 4+ strokes working systemically
- [ ] Final art for Attic + Crayon Country, with line boil, stepped animation and the Blank effect
- [ ] One set piece (crayon rocket ride)
- [ ] One Doodle Duel with the persistent scoreboard
- [ ] Adaptive duet music responding to player distance
- [ ] Playtested by 10+ pairs. Average fun rating ≥ 4/5 from **both** roles.

## Team (minimum viable)
| Role | Phase 0–1 | Phase 2+ |
|---|---|---|
| Game designer / gameplay programmer | ✅ core | ✅ |
| Technical artist (shaders, StyleProfiles, pipeline) | ✅ spikes | ✅ |
| 2D/3D artist (characters, kits, scans) | part-time | ✅ |
| Writer / narrative designer | part-time | ✅ |
| Composer / sound designer | — | contract |
| Network programmer | — | contract or upskill |
| QA / playtest coordinator | volunteers | part-time |

## Scope levers (if we need to cut)
Ordered from least painful to most painful:
1. Fewer Doodle Duels (1 per chapter instead of 2).
2. Shorter Chapter 6 (finale + credits sequence only).
3. Avatar skins: reskin with materials instead of new meshes per chapter.
4. Merge Chapters 2 & 3 ("The Cardboard Comic").
5. Make the Ch3 comic and Ch4 notebook chapters **2.5D** (cheaper levels, still on-theme).
6. Drop Free Page mode to post-launch.
7. Last resort: 4 chapters total (Crayon, Cardboard, Notebook, Unfinished) + New Page epilogue.

**Never cut:** the tool swap in Chapter 5, the Shared Brush finale, the Blank's color mechanic, couch co-op.
