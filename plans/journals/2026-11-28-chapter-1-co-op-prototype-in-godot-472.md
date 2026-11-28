---
title: Chapter 1 co-op prototype in Godot 4.7.2
date: 2026-11-28
summary: "Playable split-screen Crayon + Kazoo prototype with input-only simulation tests, verified Web/macOS exports, and review fixes for solo gap crossing and pad rejoin."
---

# Chapter 1 co-op prototype in Godot 4.7.2

## What happened
- Built a Godot 4.7.2 (GDScript, Compatibility renderer) prototype of Chapter 1 on branch `feat/ch1-coop-prototype`, following plan `plans/261128-1914-ch1-coop-prototype`: Wren's Crayon (max 2 colored drawings) and Ollie's Kazoo (wake/freeze), four rooms (caterpillar bridge, bird elevator, two-drawing juggle, rain-cloud flower stairs), lava respawn at checkpoints, goal needs both players, split-screen, gamepad join/rejoin, HUD, title → join → playing → complete.
- Integrity gate: the editor zip from downloads.godotengine.org matched the official SHA512-SUMS (fetched from the SourceForge mirror of the GitHub release; GitHub is unreachable from this session). The export templates' official hash is pinned in `tools/export-builds.sh`.
- Running the downloaded binary was blocked by the session's auto-mode classifier until the integrity check passed and the user directed testing on Linux and in the browser.
- Test runner (`tools/run-godot-tests.sh`) runs one headless Godot process per test file with `--fixed-fps 60`; it fails on failed asserts, script/parse errors, zero-assert tests and timeouts, proven by `--self-check` against planted failures.
- Independent code review found the suite green while real play broke:
  - Critical: Wren alone crossed every 8 m gap by launching off a caterpillar she had colored (asleep, 0.7 m over the gap); any freeze plus a jump also crossed. Root cause: the solo-bypass test only jumped from the platform edge.
  - Critical: a pad reconnecting with the same device id could never rejoin (claim() rejected the old id, connect events were ignored), so the game stayed paused forever.
  - Important: completing via the goal Area3D paused physics bodies inside a physics callback (engine ERROR).
- Each was reproduced by a new test that fails on the old code, then fixed: 10 m gaps, curled caterpillars fully on the near ledge (tail inset 1.7 m), glide fall cap 3.0 m/s, level positions computed from tuning constants; same-id reconnect resumes and a waiting player gets the next A press; deferred completion; kazoo prefers a moving ridden drawing; keyboard joins keep their slot.

## Decision
- Godot 4.7.2 over Three.js, Unity and Unreal: the prototype code carries into production and web export still gives a browser build.
- Build outputs go to `exports/` because the AgentKit context hook blocks `build/` and `dist/` paths.
- Freeze timing kept forgiving on purpose: freezes at 15%/30% of the stretch fail, 45%+ cross (about 3 s per 5 s cycle).

## Evidence
- 16 test files / 54 tests pass, including a start-to-goal playthrough driven only by simulated controller input (~39 s game time).
- Web export boots to `playing` in headless Chromium (`tests/e2e/web-smoke.test.cjs`); macOS universal zip exports with an ad-hoc signature.
- Real-render screenshots in `design/renders/prototype/` (Xvfb + Mesa software GL).

## Next steps
- Launch the Mac build and run the first-run checklist in `docs/08-prototype.md` (postponed by the user).
- Playtest with 8–10 pairs using the playtest script; tune gaps and freeze window from data.
- Create the GitHub repo and connect it, then open the PR (vibe steps 5 and 10–13 are pending).

> Historical work record — not durable authority. Prefer docs/specs/ADRs for current decisions.
