# Piece I · Docs for the whole gray-box game
Worktree `/Users/hwiii/Github/margins-wt/docs`, branch `gp/docs`.

You own: README.md, docs/02-gameplay.md (only its prototype notes), docs/06-roadmap.md (status notes), docs/07-open-questions.md (decision log rows), docs/08-prototype.md. Nothing else.

The game now has, on this branch: chapter select (title → select → join → play → results; Esc/B on results returns to select), the Prologue, Chapter 1 complete (rooms 1–5, crayon rocket, Scribble Beast), Chapters 2–6, two Doodle Duels with a saved scoreboard, shared moves (dash, grab/carry/throw, heavy objects, ladders, revive, ping), orbit cameras, character animation. LAN online (piece F) is landing separately; its notes will be at /Users/hwiii/Github/margins-wt/online/plans/261130-0032-full-gameplay-greybox/reports/online.md (read it when it exists; if it doesn't exist when you're otherwise done, write the online section from /Users/hwiii/Github/margins-wt/online/game/scripts/net/ and main.gd there, and say so in your report).

Sources of truth: every notes file in plans/261130-0032-full-gameplay-greybox/reports/, then the code (input_setup.gd for every key and button, registry.gd for the menu, each chapter's build.gd for rooms and tuning). Verify each control and number against the code before writing it.

Do:
1. docs/08-prototype.md becomes the guide to the whole gray-box game: how to play (editor, browser, Mac; chapter select; online host/join), one controls table for gamepad, keyboard Wren and keyboard Ollie (move, jump/glide, tool, dash, grab/revive/hold, ping, camera, start, back), the rules on screen, a section per chapter and per duel (rooms, what each player does, design intent, key tuning), the playtest script (keep it), the first-run checklist (updated for the new controls), known limitations (collect from the notes), and the developer table (add the online test command). Keep it under 800 lines; move nothing to new files.
2. README: the Play section and Status reflect the whole gray-box game (chapters, duels, online), test count from `tools/run-godot-tests.sh` on your branch.
3. docs/02: fix the prototype note under Controls (RT is the tool, RB is ping; right stick turns the camera).
4. docs/06: update Phase 1's status note to what is built now and what still needs the playtest gate.
5. docs/07: add decision-log rows dated 2026-11-30 for the decisions in the notes (chapter registry + select, revive and the both-down respawn rule, dash kept under every solo gap, orbit cameras with camera-relative movement, on-twos procedural animation, host-authoritative LAN on port 24565).
Write plainly, in complete sentences, like the existing docs. Commit on your branch, then `perch report`.

## Rules for every piece
- Work only in your worktree; first `cd` there. Godot 4.7.2 is on PATH as `godot`. Read plan.md (the contract) first, then the existing code you build on.
- Gray-box quality: simple meshes from Looks/Palette, readable ▲/● cues, levels as data. Gameplay over polish.
- Every co-op challenge must be impossible alone; prove at least one per chapter in a test.
- Commit early and often on your branch. Full test suite must pass before your final commit.
- Hard stop for new work: **03:15 ET**. Then commit what passes, write your notes file, and `perch report`.
- Out of scope: final art, audio, story, bosses/set pieces for Chapters 2–6, double jump, manual aim, online (except piece F).
- Never push, merge, rebase other branches, or edit files another piece owns. If you need a change in someone else's file, say so in your report instead.
- Stop and report blocked only for a failure you can't explain after real diagnosis.
