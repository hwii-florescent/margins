# Piece I · Docs: notes

Branch `gp/docs`. Docs only; no code changed. Full suite on this branch: 42 test files passed, 0 failed (`tools/run-godot-tests.sh`).

## What changed

- `docs/08-prototype.md` is now the guide to the whole gray-box game (about 340 lines): how to play (editor, browser, Mac), the title → select → join → play → results flow, online host/join, one controls table (gamepad, keyboard Wren, keyboard Ollie: move, jump/glide, tool, dash, grab/revive/hold, ping, camera turn and tilt, start, back), the shared moves, the rules on screen, a section per chapter (Prologue, 1–6) and for the duels with rooms, what each player does, design intent, key tuning and the co-op tests, the playtest script (kept, with a chapter column), the first-run checklist for the new controls, known limitations collected from every notes file, and the developer table with `tools/run-online-test.sh`.
- `README.md`: the Play section and Status describe the whole gray-box game (chapters, duels, online); test count 42.
- `docs/02-gameplay.md`: the prototype note under Controls now says RT is the tool, RB is ping, and the right stick turns the camera.
- `docs/06-roadmap.md`: Phase 1's status note (2026-11-30) lists what's built and says the playtest gate still needs 8–10 pairs.
- `docs/07-open-questions.md`: six decision-log rows dated 2026-11-30 (registry + select, revive and both-down respawn, dash kept under every solo gap, orbit cameras with camera-relative movement, on-twos procedural animation, host-authoritative LAN on port 24565).

## Controls, rooms and tuning

All of them are in `docs/08-prototype.md`. Every key and button was checked against `input_setup.gd`, the menu against `registry.gd` and `main.gd`, and the numbers against the constants in each chapter's scripts.

## Partial / for the orchestrator

- **Re-checked after the merge (ab186f2):** the online section of 08 and README now match the merged `main.gd`, `scripts/net/` and `reports/online.md` (controls on the joining machine, who decides what, leaving, online limitations, the online check). Test count is 43 (suite: 43 passed, 0 failed). docs/05 no longer calls the game only a Chapter 1 prototype.
- **Online notes didn't exist** when I first finished (`margins-wt/online/.../reports/online.md`). The online section, the online test command and the 07 row come from `margins-wt/online/game/scripts/net/`, `main.gd` and `tools/run-online-test.sh` on `gp/online` at commit de268f5. Re-check them against the online notes after that branch merges.
- The test count (42) is for this branch. Merging `gp/online` adds `test_net_snapshot.gd` (43); update README and the code map in 08 if you want the merged number.
- `docs/05-tech-stack.md` still says "Chapter 1 prototype" in two places. It isn't in my ownership list, so I didn't touch it.
- The screenshots in 08 still show only Chapter 1's rooms 1–4 (the tour in main.gd and the recording tool stop there); the doc says so.
