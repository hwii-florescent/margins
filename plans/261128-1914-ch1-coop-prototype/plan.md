---
title: "Chapter 1 co-op gameplay prototype (Godot)"
description: "A playable Godot 4.7 prototype of Chapter 1's co-op gameplay (Crayon + Kazoo) with split-screen, four challenge rooms, automated tests, builds, and the prototype design doc."
status: completed
priority: P1
effort: 2d
branch: feat/ch1-coop-prototype
tags: [feature, gameplay, godot, prototype]
blockedBy: []
blocks: []
created: 2026-11-28
---

# Chapter 1 co-op gameplay prototype (Godot)

## Overview

A playable Godot 4.7 prototype of Chapter 1's co-op gameplay (Crayon + Kazoo) with split-screen, four challenge rooms, automated tests, builds, and the prototype design doc. It answers the Phase 1 roadmap gate in `docs/06-roadmap.md`: do pairs know what to do quickly, and is doing it together fun?

## Contract

- **Outcome:** two people can play Chapter 1 start to finish on one computer (split-screen, keyboard and/or two gamepads): color in drawings, wake and freeze them, cross four challenge rooms, and reach the goal flag.
- **Constraints:** Godot 4.7.2 (latest stable), GDScript, Compatibility renderer (web + software GL), project in `game/`, colors from `design/palettes.json`, no third-party addons (GitHub downloads are blocked in this session), no GitHub push/PR (no remote yet).
- **Non-goals:** online co-op, final art, voice/music, Chapters 2–6, Doodle Duels, consoles, save files.
- **Acceptance criteria:** see Success Criteria below.

## Decisions

- Engine is **Godot 4.7.2**, chosen by the user over Three.js (prototype code carries over into production; web export still gives a browser build).
- Levels are **built from a GDScript data description** (`level_data.gd` → `level_builder.gd`) instead of hand-written `.tscn` files: text-friendly, testable, easy to tune.
- Tests use a **small built-in GDScript test runner** (`tools/run-godot-tests.sh` running `game/tests/run_test_file.gd` once per test file, headless), because addon downloads (GUT, gdUnit4) come from GitHub, which this session cannot reach.
- Scope Challenge: **HOLD SCOPE** (no `--yagni`); the full requested scope is delivered.
- Builds: **Web + macOS** (the user plays on a Mac and in the browser).
- Controls: tuned for **two gamepads** (device 0 → Wren, device 1 → Ollie), with a shared-keyboard fallback for testing.

## Phases

| # | Phase | Status |
|---|-------|--------|
| 1 | [Phase 1: Start](./phase-01-start.md) | Pending |
| 2 | [Phase 2: Level-And-Simulation](./phase-02-level-and-simulation.md) | Pending |
| 3 | [Phase 3: Rendering-And-Split-Screen](./phase-03-rendering-and-split-screen.md) | Pending |
| 4 | [Phase 4: Build-And-E2E](./phase-04-build-and-e2e.md) | Pending |
| 5 | [Phase 5: Prototype-Docs](./phase-05-prototype-docs.md) | Pending |

## Success Criteria

- [x] The Godot download passes the integrity gate (official SHA-512 match recorded below) before Godot runs.
- [x] `./tools/run-godot-tests.sh --self-check` proves the runner catches failed asserts, runtime errors, hangs, zero-assert tests and parse errors; `./tools/run-godot-tests.sh` then exits 0 with every test passing. *(16 files, 54 tests.)*
- [x] Every room, and one full start-to-goal playthrough, is completed in simulation using only simulated controller input; solo jump + glide can't cross any lava gap. *(test_room1–4_sim, test_chapter_playthrough_sim, test_solo_bypass_sim)*
- [x] Screenshots from a real render show split-screen, readable orange ▲ / blue ● cues, and the palette look. *(design/renders/prototype/, Xvfb + Mesa software GL)*
- [x] Verified-template Web and macOS builds exist (Mac zip with SHA-256), and the current web build boots to `playing` in headless Chromium. *(The Mac build is exported but not launched yet; the user postponed Mac testing.)*
- [x] `docs/08-prototype.md` explains how to play, the controls, each room's design, tuning values, and a playtest script.

## Risks

- **Godot must pass the integrity gate and be allowed to run.** Running it is blocked until the user verifies the official SHA-512 and adds the permission rules. If verification fails or is skipped, delete the download and build on the user's Mac instead.
- Software rendering (no GPU) makes screenshots slow; keep capture resolution small.
- The web `.wasm` may exceed artifact hosting limits; fall back to a downloadable zip.
- Two players on one keyboard can hit key-ghosting; gamepads are the primary input and the keyboard is only a fallback.

## Validation Log

### Session 1 — 2026-11-28
**Trigger:** vibe pipeline plan gate before implementation
**Questions asked:** 4

#### Verification Results
- **Tier:** Full (5 phases)
- **Claims checked:** 11
- **Verified:** 10 | **Failed:** 0 | **Unverified:** 1

Verified: `design/palettes.json:19` (wren `#FF8A3D`), `docs/06-roadmap.md:24` (10-second gate), `docs/02-gameplay.md:81-84` (the four Chapter 1 challenges), `docs/03-art-direction.md:105-106` (▲/● cue language), `README.md`, `docs/05-tech-stack.md`, `docs/06-roadmap.md`, `docs/07-open-questions.md`, `tools/`. All other paths are marked Create. Unverified: Godot can run in this session (blocked pending the user's permission rule).

#### Questions & Answers

1. **[Risks]** Running Godot here is blocked by an automatic safety check. How to handle it?
   - Options: I'll allow it (Recommended) | Test on my computer | Pause the prototype
   - **Answer:** I'll allow it
   - **Rationale:** without running Godot nothing in phases 1–4 can be verified.
2. **[Scope]** Which computer will you play on (which desktop builds to export)?
   - Options: Windows | Mac | Linux | Browser only
   - **Answer:** Mac
   - **Custom input:** "mac and browser"
   - **Rationale:** sets Phase 4 export targets.
3. **[Tradeoffs]** How will two people control the prototype?
   - Options: Mix of both (Recommended) | Two gamepads | One shared keyboard
   - **Answer:** Two gamepads
   - **Rationale:** sets default bindings and tuning (stick deadzone, button layout).
4. **[Architecture]** How should levels be built?
   - Options: From a data file (Recommended) | Hand-placed in the editor
   - **Answer:** From a data file
   - **Rationale:** confirms `level_data.gd` → `level_builder.gd`.

#### Confirmed Decisions
- Godot runs in this session once the user adds the permission rules. *(Superseded by the Red Team Review: an integrity gate comes first.)*
- Export targets: Web + macOS (Godot's built-in ad-hoc signing). *(The first-launch instruction was corrected by the Red Team Review: macOS 15+ uses Privacy & Security → Open Anyway.)*
- Gamepads first: left stick move, A jump/glide, RT (or RB) use tool; keyboard fallback kept. *(Red Team: tool moved off X, which the gameplay doc reserves for grab/interact.)*
- Levels from data.

#### Impact on Phases
- Phase 1: input setup prioritizes joypads (deadzone, button map); keyboard stays as fallback.
- Phase 3: HUD and title screen show gamepad prompts first.
- Phase 4: export presets Web + macOS instead of Linux + Windows.

## Implementation Notes (differences from the phase files)

- Lava, checkpoint and goal triggers share one `zone.gd` (with a `kind`) instead of three scripts.
- The `start` action also confirms (results screen); no separate `confirm` action was needed.
- Builds go to `exports/`, not `build/`: the installed AgentKit context hook blocks `build/` and `dist/` paths.
- The browser test is `tests/e2e/web-smoke.test.cjs` (CommonJS, so the preinstalled Playwright library resolves).
- Test helpers live in `game/tests/support/`; marker and HUD tests share `test_markers_hud.gd`, and respawn and goal share `test_respawn_goal_sim.gd`.
- The caterpillar's full length is tail inset 0.5 m + gap 8 m + overhang 1 m = 9.5 m.
- `rendering/textures/vram_compression/import_etc2_astc` is on (required for universal macOS exports).
- HUD player shapes are drawn instead of typed, because the web build's font has no ▲ / ● glyphs.

## Code Review — 2026-11-28

A fresh-context reviewer found 11 issues (2 Critical, 2 Important, 7 Minor). Each Critical and Important one was reproduced by a new test that fails on the old code, then fixed:

- **Critical: solo crossing.** Wren could launch off a caterpillar she colored herself, and any freeze plus a jump crossed. Fixed by widening gaps to 10 m, keeping curled caterpillars fully on the near ledge (tail inset 1.7 m), and capping glide fall at 3.0 m/s. Tests: best-effort solo jumps from ledges and off asleep caterpillars; a freeze-timing sweep.
- **Critical: same-ID pad reconnect stayed paused forever.** Reconnecting now resumes play, and a waiting player gets the next A press.
- **Important: engine error on reaching the goal.** The state change now runs deferred, outside the physics callback. Test: finish through the real goal zone.
- **Important: no real timing in room 1.** Fixed by the retune above.
- **Minor:**
  - Kazoo now prefers the moving ride.
  - A keyboard join keeps its slot, and stray pads are ignored mid-game.
  - Export temp files are cleaned up.
  - The import log goes to a private temp file.
  - The e2e server is hardened (bad URLs, directories, stream errors), and plain engine errors now fail the browser test.
  - Scripts are portable to macOS.
- Level positions are now computed from tuning constants (`level_data.gd`), and tests read them from there.

## Integrity Gate

### Result — 2026-11-28: PASSED
- Official `SHA512-SUMS.txt` for 4.7.2-stable, fetched from the SourceForge mirror of the GitHub release (`sourceforge.net/projects/godot-engine.mirror/files/4.7.2-stable/`), since GitHub is unreachable from this session and the user couldn't check from their computer.
- `Godot_v4.7.2-stable_linux.x86_64.zip`: official `9aa00f7a605200940bce3027a567b782f49bd8e940dd06ae9e987bd65aee1b1467edd56ed84fcdcbdd44354bf613bdbb4e5d2913e925850368e150c59ed54c65`. The download from downloads.godotengine.org matches exactly.
- `Godot_v4.7.2-stable_export_templates.tpz`: official `ca4d71c4d7b81dfc15d1a98baa07534aa95b03fdda78a0075b06672e1648d2e5f40980c9adc28d23e1b92e732ee7bf3461997aa804af74ec2fcd7a93ccb84079` (pinned in `tools/export-builds.sh`).
- User direction: Mac testing is postponed; test on Linux and in the browser first.

## Red Team Review

### Session — 2026-11-28
**Reviewers:** Security Adversary (Fact Checker), Failure Mode Analyst (Flow Tracer), Assumption Destroyer (Scope Auditor)
**Findings:** 15 after deduplication (15 accepted, 0 rejected; 4 accepted with a modified fix). User decision: "Apply all 15".
**Severity breakdown:** 2 Critical, 8 High, 5 Medium

| # | Finding | Severity | Disposition | Applied To |
|---|---------|----------|-------------|------------|
| 1 | Godot download not checksum-verified; consent given without that information | Critical | Accept (modified: integrity gate; no mandatory sandbox, since verification removes the root cause) | Phase 1 step 0, plan Risks |
| 2 | Test runner can pass on crashes, hangs, unawaited or zero-assert tests | Critical | Accept | Phase 1 |
| 3 | Export templates unverified, unsafe download/unpack, wrong location | High | Accept | Phase 4 |
| 4 | macOS 15+ Gatekeeper flow, missing bundle ID, untested Mac build | High | Accept (modified: document only Apple's Open Anyway flow, no `xattr`) | Phase 4, Phase 5 |
| 5 | Fresh checkout breaks the gate; `.godot/` ignored too late | High | Accept | Phase 1 |
| 6 | Targeting breaks the bird and cloud rooms; only room 1 tested through input | High | Accept | Phase 1, 2, 3 |
| 7 | Room 1 freeze window undefined | High | Accept | Phase 2 |
| 8 | Jump + glide lets one player cross alone | High | Accept | Phase 2, 5 |
| 9 | Drawing state split across objects; bird base-class conflict | High | Accept | Phase 1, 2 |
| 10 | Web e2e log lines have no owner; stale-build and server-lifecycle risk | High | Accept (modified: `node:test` + preinstalled Playwright, no new packages) | Phase 3, 4 |
| 11 | Camera-relative movement undefined for split-screen and sims | Medium | Accept | Phase 2 |
| 12 | Non-deterministic simulation timing | Medium | Accept | Phase 1, 2 |
| 13 | Fixed gamepad device numbers; title skippable by jump | Medium | Accept | Phase 1, 3, 5 |
| 14 | No lookup keys for chapter colors | Medium | Accept (modified: reuse the `ch1.<Name>` keys from `build_scenes.py`, no design-file change) | Phase 1, 3 |
| 15 | Bare `godot` command not on PATH | Medium | Accept | Phase 1, 3, 4 |

Not adopted: Git LFS right now (no remote yet; prototype screenshots are small; revisit when the repo is connected).

### Whole-Plan Consistency Sweep
- Files reread: plan.md, phase-01-start.md, phase-02-level-and-simulation.md, phase-03-rendering-and-split-screen.md, phase-04-build-and-e2e.md, phase-05-prototype-docs.md
- Decision deltas checked: 9 (integrity gate, test wrapper name, kebab-case script names, gamepad tool button, Mac first-launch flow, e2e tooling and port, world-axis movement, palette keys, success criteria)
- Reconciled stale references: 4 (runner path in Decisions, bare `godot` gate commands, script file names, X tool button)
- Unresolved contradictions: 0

<!-- slug: ch1-coop-prototype -->
