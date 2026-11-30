# Piece C · Chapters 2 and 3
Worktree `/Users/hwiii/Github/margins-wt/ch23`, branch `gp/ch23`.

You own: `game/scripts/chapters/ch2/*`, `game/scripts/chapters/ch3/*`, tests `game/tests/test_ch2*.gd`, `game/tests/test_ch3*.gd`, and optional helpers in `game/tests/support/ch2_sim.gd` / `ch3_sim.gd`.

Build (docs/02 "Chapter 2" and "Chapter 3"), replacing the placeholder build.gd files:
- **Chapter 2 · Cardboard Kingdom, 4 rooms.** Tape Gun (Wren): shoot an orange ▲ anchor, then a second; a tape strip stretches between them (level = tightrope/bridge, sloped = zipline, around an object = strap). Max 2 strips; a third removes the oldest. Scissors (Ollie): cut blue ● dashed "cut here" lines: flaps fold out as ramps/doors/bridges, ropes and tape snip. Rooms: flap bridge (he cuts a flap, she tapes it level), counterweight lift (she stands on a platform, he snips the counterweight rope, she rises; she tapes a zipline back down for him), zipline relay (she tapes ziplines ahead while he cuts open cardboard walls), and one combining room of your design.
- **Chapter 3 · The Panel Seas, 2–3 rooms.** POW! Gloves (Wren): hold tool to charge, release to punch a shockwave that launches objects in a line and rings comic bells (switches). Speech Bubbles (Ollie): makes a bubble platform in front of him that drifts up and pops after a few seconds, max 3. Rooms: bubble ferry (he rides a bubble, she POWs it across a gap), bubble stairs (he stacks bubbles so she reaches a high bell before they pop), optional return-to-sender.
- Each chapter: start-to-goal playthrough test with simulated input only, plus a "one player alone can't" test. Unit-test tool rules (strip limit, bubble limit/lifetime, charge).
- Online contract: entities in group "net_sync", net_get/net_set for state-driven looks.

## Rules for every piece
- Work only in your worktree; first `cd` there. Godot 4.7.2 is on PATH as `godot`. Read plan.md (the contract) first, then the existing code you build on.
- Gray-box quality: simple meshes from Looks/Palette, readable ▲/● cues, levels as data. Gameplay over polish.
- Every co-op challenge must be impossible alone; prove at least one per chapter in a test.
- Commit early and often on your branch. Full test suite must pass before your final commit.
- Hard stop for new work: **03:15 ET**. Then commit what passes, write your notes file, and `perch report`.
- Out of scope: final art, audio, story, bosses/set pieces for Chapters 2–6, double jump, manual aim, online (except piece F).
- Never push, merge, rebase other branches, or edit files another piece owns. If you need a change in someone else's file, say so in your report instead.
- Stop and report blocked only for a failure you can't explain after real diagnosis.
