# Piece B · Chapter 1 complete

Chapter 1 now plays from the start through the boss to the goal. A run driven only by simulated input finishes in about 79 seconds of game time with 0 respawns (`test_chapter_playthrough_sim`). The full suite passes in this worktree: 21 test files, 0 failed.

## Controls

The controls haven't changed from the prototype (docs/08-prototype.md#controls): move, jump (hold to glide), and use the tool (RT/RB, keyboard E for Wren and / for Ollie). Aim is automatic: the tool picks the best target in front of you and marks it with the yellow ring. Nothing new is bound. Piece A's dash, grab, ping and revive will work here once merged.

## Rooms after room 4

Room 4's flower stairs now lead up to the high ledge (top y = 10.5) instead of the goal. The rest of the chapter is on that level.

1. **Room 5 · Protect.** Two Erasers (blue-gray rubber blocks) start in the entrance corners. They chase the nearest standing player across the room and knock them down on touch (`player.knock_down()`), then back off for 1.5 s. Wren colors the lamp and Ollie wakes it. While it shines (awake or frozen), the Erasers shrink and run back to their burrows. Under that light, both bridge gap 5 with caterpillar_5 the usual way: color, wake, freeze at full stretch, cross.
2. **Set piece · crayon rocket.** At the pad, the rocket's deck is level with the floor. Once both players stand on it for 0.5 s it lifts off, and they stay seated for the flight (their tools still work). It flies a fixed path through 3 rings. Before each ring, one missing part shows a dotted outline: the left fin, then the right fin, then the nose. Wren colors the part and it locks in for good, which also frees her crayon slot. That wakes the booster's blue ● Zzz cue, and Ollie toots to fire it. If the rocket reaches a ring without the booster firing, it's a miss: the rocket returns to the pad and both players respawn at the pad checkpoint to retry. There is no game over. After the last ring it lands at the arena's edge.
3. **Boss · the Scribble Beast.** The beast sits in the middle of the arena, with 4 lamps around it, and fears the dark. While any lamp shines, the beast knocks the longest-lit lamp over (it fades back to an outline) every 4 s. Two lamps shining at once add to its calm, shown as "Calm N%" above it. At 5 s of calm in total it gets drowsy, and the giant nightlight appears behind it as an orange ▲. Wren colors it and Ollie wakes it, the beast falls asleep (Zzz), and the gate opens. Both players walk into the goal zone behind the gate to finish.

## Tuning (all in `level_data.gd` and the entity scripts)

| What | Value | Where |
|---|---|---|
| Eraser chase / flee speed | 2.0 / 4.0 m/s (players run 5.5) | eraser.gd |
| Eraser touch reach, chase range, cooldown | 0.75 m, 20 m (its whole room), 1.5 s | eraser.gd |
| Rocket speed, ring spacing, ring rise | 6.5 m/s, 26 m (4 s per ring), +4 / +7 / +4 m | rocket.gd, level_data.gd |
| Beast knock interval | 4 s | scribble_beast.gd |
| Lamps needed at once / calm needed | 2 (equal to Wren's crayon limit) / 5 s total | scribble_beast.gd |
| Room 5 depth, pad depth, arena | 18 m, 8 m, 18 x 18 m | level_data.gd |

## Shared-contract notes

- `drawing.gd` gains `enabled`: a disabled drawing ignores both tools and hides its cue. Rocket parts, the booster and the nightlight use it. It also gains `marker_height`, which the builder now reads instead of a name check.
- The crayon tool drops drawings that faded by other means (knocked over) or were locked in (rocket parts) from Wren's 2 slots before coloring and in its HUD text.
- Online: every drawing, the flowers, the Erasers, the rocket, the beast and the gate are in group `net_sync`, and each has `net_get()`/`net_set()` (the gate needs only the visibility sync). Drawings send their state, motion time and `enabled`. `test_ch1_net_sync` copies a host level into a second level and checks that it mirrors the host.
- New `sim.gd` helpers: `walk_to({id: point})`, `aim(id, point)` (turns a player with a short analog nudge), `anyone_downed()`, `rocket()`, `beast()`, `fly_rings(n)`, and `room5()`/`room6()`/`room7()`. `room4()` now ends on the high ledge. `start_room` covers rooms 5–7 (checkpoints 6–8).
- `goal_z` now points at the goal past the arena gate, at the same height as before (y = 10.5). `test_finishing_through_the_goal_zone` passes unchanged.

## Tests that prove co-op

- **Room 5** (`test_room5_protect_sim`): without the lamp an Eraser knocks a player down. Wren can color the lamp alone, but it never shines and the Erasers keep coming. With the lamp shining (even frozen) nobody is knocked down for 8 s. The solo-jump test now also covers gap 5.
- **Rocket** (`test_rocket_sim`): it won't launch with only one player aboard, Ollie can't fire the booster before Wren colors the part, and a miss sends both back to the pad, after which the retry works.
- **Boss** (`test_boss_sim`): Wren alone can color both lamps, but the beast never calms. The beast knocks over the oldest lamp. The closed gate stops a player.

## Partial or known gaps

- **Revive:** a knocked-down player stays down until piece A's partner revive is merged. Until then, being knocked down in room 5 during real play is a soft lock. The tests avoid it or don't need a revive.
- **Erasers:** they have no idle wander. With no target they go home.
- **Beast:** it doesn't harm players, only lamps. Its collision sphere blocks the middle of the arena.
- **Out of my ownership:** `tests/support/record_playthrough.gd` still plays only rooms 1–4, so a recorded video stops at the ledge. It should add `sim.room5`, `sim.room6` and `sim.room7`. The screenshot tour in `main.gd` (piece F) stops at room 4. `docs/08-prototype.md` doesn't yet describe the new rooms or tuning; that's for the orchestrator.
