---
phase: 4
title: "Phase 4: Build-And-E2E"
status: pending
priority: P2
effort: "3h"
dependencies: [3]
---

# Phase 4: Builds and End-to-End Check

## Goal
Produce verified Web and macOS builds, and smoke-test the web build in a real browser.

## Files to Create / Modify
- Create: `game/export_presets.cfg`: **Web** (single-threaded; no SharedArrayBuffer headers needed) and **macOS** (universal; bundle identifier `com.themargins.prototype`; built-in ad-hoc signing; no custom template paths) <!-- Red Team: finding 4 -->
- Create: `tools/export-builds.sh` <!-- Red Team: finding 3 -->
  - Pins the official SHA-512 of `Godot_v4.7.2-stable_export_templates.tpz` (from the integrity gate).
  - Downloads with `curl -fsSL --proto '=https'` from downloads.godotengine.org into a fresh temporary directory.
  - Verifies the hash before unpacking, and again whenever a cached copy is reused.
  - Rejects archive entries outside `templates/` or containing `..`.
  - Installs into Godot's standard folder `~/.local/share/godot/export_templates/4.7.2.stable/` and checks that `version.txt` reads `4.7.2.stable`. Any mismatch aborts.
  - Writes `game/data/build_id.txt` (git short hash + UTC time), exports `build/web/` and `build/macos/the-margins-prototype.zip`, and writes `build/macos/SHA256.txt`.
- Create: `tests/e2e/web-smoke.test.mjs` (`node:test` + the preinstalled `playwright` library, so no new packages) <!-- Red Team: finding 10 -->
  - Starts its own static server inside the test, bound to `127.0.0.1:8765` and serving only `build/web` (no path traversal, correct `.wasm` MIME type).
  - Fails if the port is busy, and closes the server in teardown.
  - Launches Chromium with software WebGL2 flags.
  - Fails fast on WebGL errors in the console.
  - Waits for `MARGINS_READY build=<id>`, which must equal `build/web/build_id.txt`; joins both players by keyboard, presses Enter, and waits for `MARGINS_STATE playing`.
- Modify: `game/scripts/main.gd` only if the e2e test reveals a mismatch in the log contract

## Tests Before
`./tools/run-godot-tests.sh` passes.

## Tests After
| Test | Proves |
|---|---|
| web smoke: the current build boots, accepts join + start, and reaches `playing` | Web build works |
| macOS zip contains `The Margins Prototype.app` with an executable, `.pck` and an ad-hoc signature; `SHA256.txt` matches | Mac build is complete (only the user can launch it) |

## Verification
```bash
./tools/export-builds.sh && node --test tests/e2e/
```
The test owns its server's lifecycle; afterwards confirm nothing is left listening on 8765 (`ss -ltnp 'sport = :8765'`).

## Risks
- The templates are about 1 GB; they're cached outside the repo and re-verified on every reuse.
- If the web build is too large to host as a page, provide a zip instead.
