# 06 · Roadmap

Durations assume a **small team (2–4 people)** and are only rough. Every phase ends with a **gate**: a question we have to answer "yes" to before going on.

## Phase 0: Paper prototype & tech spikes *(2–4 weeks)*
It fits the theme: **prototype it on actual paper first.**

- **Paper level sketches:** draw top-down maps of 10 challenges for the Chapter 1 and Chapter 2 tool pairs, then talk them through with two people ("I color it, you toot it..."). Cut any challenge where people don't know what to do within ~10 seconds.
- **Engine tech spikes** (see [Tech Stack](05-tech-stack.md#one-week-tech-spike-gono-go)): two tools on networked 3D objects, two-device input + online sync, runtime style swap.
- **Story:** lock the beat sheet; write the Prologue + Chapter 1 script draft.
- **Art:** first scan library (crayon, paper, cardboard); style-frame paintings for Ch1 and Ch4.
- 🚪 **Gate:** *Do people grin when they make a combo on paper? Does the engine pass all three spikes?*

## Phase 1: Core mechanic prototype *(6–8 weeks)*
Gray-box only, no final art.

> **Status (2026-11-30): the whole game is playable as a gray box, ready for the playtest gate.**
> [08 · Prototype](08-prototype.md) has a chapter select with the Prologue, Chapters 1–6 and two Doodle Duels (tic-tac-toe and hopscotch, with a saved scoreboard). Every chapter has its tool pair, and every co-op room is proved impossible alone by a test.
> Chapter 1 is complete: rooms 1–5 covering every challenge type (sequence, timing, hold & go, juggle, protect), the lamp drawing, the crayon rocket set piece and the Scribble Beast boss.
> Everyone has dash, grab/carry/throw, heavy objects, ladders, revive and ping. Each player has an orbit camera, and the characters have stepped procedural animation. Local split-screen and host-authoritative LAN online both work.
> Not built: set pieces and bosses for Chapters 2–6, final art, audio, double jump and manual aim.
> The gate itself still needs 8–10 playtest pairs.

- Both characters: movement, glide, carry, revive, ping.
- **Chapter 1 tools:** Crayon + Kazoo, with 4 drawing types (caterpillar, bird, cloud, lamp).
- **Chapter 2 tools:** Tape Gun + Scissors, so we prove the "new pair per chapter" idea early.
- **8–10 challenge rooms** covering all challenge types (sequence, timing, hold & go, juggle, protect).
- Local split-screen. Basic online over LAN.
- One Doodle Duel (tic-tac-toe).
- **Playtest with 8–10 pairs** (mixed experience: one gamer + one non-gamer per pair).
- 🚪 **Gate:** *Do pairs know what to do within ~10 seconds of entering a room? Is doing it together fun? Does neither player feel like the helper?*

## Phase 2: Vertical slice *(3–4 months)*
**The first ~20 minutes at shippable quality:** Prologue + first half of Chapter 1.

- Final art direction for the real world + Crayon Country (StyleProfile system working).
- Wren and Ollie final designs (real-world + crayon skins), Sir Bonk.
- Online co-op over Steam (invite flow, host migration not required).
- "Two Hands" theme: Attic + Crayon versions; adaptive duet layering.
- Temp VO for the leads (or the real cast, if budget allows).
- Accessibility basics: remapping, subtitles, aim assist, adjustable timing windows, color-safe markers.
- 🚪 **Gate:** *Would a stranger wishlist this after a 2-minute trailer of the slice? Is it good enough to pitch to publishers or crowdfunding?*

## Phase 3: Production *(12–24 months, depends on team and scope)*
- Chapters 1 → 6 + Epilogue, built **in order** (story and mechanics escalate together).
- Per chapter: kit + StyleProfile → tool pair → challenge rooms → set piece → boss → duels → Lost Pages.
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
- [ ] Crayon + Kazoo complete, with 4+ drawing types and every challenge type used at least once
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
5. Use more **fixed or side-on 3D cameras** in parts of Ch3 and Ch4. Levels stay 3D but need less art from every angle.
6. Drop Free Page mode to post-launch.
7. Last resort: 4 chapters total (Crayon, Cardboard, Notebook, Unfinished) + New Page epilogue.

**Never cut:** the tool swap in Chapter 5, the Shared Brush finale, the Blank's color mechanic, couch co-op.
