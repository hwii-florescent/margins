---
phase: 5
title: "Phase 5: Prototype-Docs"
status: pending
priority: P2
effort: "2h"
dependencies: [4]
---

# Phase 5: Prototype Docs

## Goal
Finish the prototype design documentation so anyone can play, test, and tune it.

## Files to Create / Modify
- Create: `docs/08-prototype.md`, covering:
  - How to play: in the Godot editor, in the browser, and on a Mac.
  - Mac first launch, per Apple's flow on macOS 15 and later: open once, then System Settings → Privacy & Security → **Open Anyway**. Never recommend `xattr` or turning Gatekeeper off. Publish the zip's SHA-256. <!-- Red Team: finding 4 -->
  - Controls (gamepads first, keyboard fallback) and the join flow.
  - Room-by-room design with intent and challenge type.
  - Tuning table (copied from `level_data.gd` / `player.gd`).
  - A playtest script with survey questions, and a first-run checklist for the user: the Mac app launches, both pads join, and each pad moves the right character.
  - Known limitations, including "double jump is not in the prototype".
- Modify: `README.md`: "Play the prototype" section and a doc table row for 08
- Modify: `docs/05-tech-stack.md`: record the engine decision (Godot 4.7.2, Compatibility renderer, a test runner that fails safe, the `GODOT` setting) and why Three.js was rejected (from the recorded brainstorm). Update the Git LFS line: deferred until a remote exists.
- Modify: `docs/06-roadmap.md`: Phase 1 prototype **ready for the playtest gate**. The gate itself still needs 8–10 pairs.
- Modify: `docs/02-gameplay.md`: the prototype's tool button is RT (X stays grab/interact)
- Modify: `docs/07-open-questions.md`: decision log rows (engine, prototype scope, Mac + web builds, gamepads first)

## Tests Before / After
Docs only. Verify every claim against code and tests: tuning values from `level_data.gd` / `player.gd`, controls from `input_setup.gd`, and only commands that were actually run.

## Verification
- Every relative link resolves (check each path exists).
- Commands in the doc were executed successfully during phases 1–4.
