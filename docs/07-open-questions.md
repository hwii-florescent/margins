# 07 · Open Questions & Decision Log

The decisions we need to make next, roughly in priority order. Each one has a **current recommendation** so we can keep moving until we decide.

## 🔴 Decide first (these change everything else)

### Q1. Who's on the team, and what can they do?
Programming? 3D art? 2D art? Writing? Music? How many hours a week?
- **Affects:** engine pick, scope, timeline.
- **Current assumption:** 2–4 people, mostly new to all three engines → Godot.

### Q2. Is this a passion project or a commercial release?
- **Affects:** budget for VO, music and porting; Steam strategy; publisher pitching.
- **Current assumption:** commercial indie release on Steam, built to be pitchable after the vertical slice.

### Q3. Does *The Margins* concept resonate, or do we pivot?
- Options: **A · The Margins** (recommended), **B · Curtain Call**, **C · Low Tide** (see [Story › Alternatives](01-story.md#alternative-concepts-in-case-we-pivot)), or mix and match.

### ~~Q4. Full 3D, 2.5D, or a mix?~~ ✅ Decided: full 3D
Third-person, split-screen. See the decision log below.

### Q4b. Do the chapter tool pairs feel right?
Crayon + Kazoo, Tape Gun + Scissors, POW! Gloves + Speech Bubbles, Clicky Pen + Desk Lamp, Pencil + Ink, Shared Brush (see [Gameplay](02-gameplay.md#the-tools-chapter-by-chapter)). Which ones excite you, and which feel weak? The paper level sketches in Phase 0 will test them.

## 🟡 Decide during Phase 0

| # | Question | Recommendation |
|---|---|---|
| Q5 | Platforms: PC + Deck first, consoles later? | Yes. Console via porting partner post-launch. |
| Q6 | Online co-op at launch, or couch-only first? | Both at launch; online is essential for a 2-player-only game. Couch first in the prototype. |
| Q7 | Buddy Pass (one copy, friend plays free)? | Yes. It's a huge reach multiplier for 2-player-only games. |
| Q8 | Character identity: names, genders, backgrounds of Wren & Ollie | Current draft is a placeholder. Workshop with the writer and get sensitivity reads where needed. |
| Q9 | How heavy should the grief storyline be? | Keep Dad's funeral as the emotional core, but make sure Ch1–3 are mostly joy. Target E10+ / PEGI 7–12. |
| Q10 | Can players pick Wren or Ollie, or are they fixed to P1/P2? | Free choice at start, locked per save. |
| Q11 | Game length | 6–8 hours; tune after the vertical slice. |
| Q12 | Working title | *The Margins* for now. Check trademark/Steam conflicts before going public. |

## 🟢 Can wait until the vertical slice

- Voice casting approach (known actors vs. newcomers; record leads together?)
- FMOD vs. native audio for production
- Dialogue tool (Dialogic 2 vs. Yarn Spinner)
- Localization languages at launch
- Free Page mode: shareable creations? Workshop support?
- Publisher vs. self-publish vs. crowdfunding

---

## Decision log

Record decisions here as we make them.

| Date | Decision | Why | Who |
|---|---|---|---|
| 2026-11-28 | Repo created; *The Margins* drafted as the lead concept | Best fit for "cooperative + creative" | — |
| 2026-11-28 | **Full 3D**, third-person, split-screen | Wanted the full 3D co-op experience | Owner |
| 2026-11-28 | **Fixed tool pair per chapter** replaces freeform drawing + word-writing | Freeform was too open-ended. Players should know what to do; the fun is doing it together (like Overcooked, Unravel). | Owner |
| 2026-11-28 | **Engine: Godot 4.7.2** (GDScript, Compatibility renderer); Three.js rejected | A real engine whose prototype code carries over, and it still exports to the web | Owner |
| 2026-11-28 | **Chapter 1 prototype:** Crayon + Kazoo, 4 rooms, split-screen, gamepads first, levels built from data | Answer the Phase 1 gate cheaply; the owner plays with two gamepads | Owner |
| 2026-11-28 | **Builds: Web + macOS**; Mac testing postponed, Linux + browser first | The owner plays on a Mac and in the browser | Owner |
| 2026-11-28 | Downloaded tools are verified against official SHA-512 sums before running | Supply-chain safety, raised by the plan's red-team review | Owner |
| 2026-11-28 | **Shared respawn checkpoint** kept: a player who falls respawns at the latest checkpoint either player reached | Nobody gets stuck behind; it's safe because neither player can reach a new checkpoint alone | Owner |
