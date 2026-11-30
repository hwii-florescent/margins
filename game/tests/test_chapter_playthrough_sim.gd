extends "res://tests/support/test_case.gd"
## The whole chapter, start to goal (rooms 1–5, the rocket, the boss), using only simulated controller input.

const Sim = preload("res://tests/support/sim.gd")


func test_full_chapter_with_inputs_only() -> void:
	var sim := Sim.new(self)
	sim.build()
	await sim.step(10)
	assert_true(await sim.room1(), "room 1")
	assert_true(await sim.room2(), "room 2")
	assert_true(await sim.room3(), "room 3")
	assert_true(await sim.room4(), "room 4")
	assert_true(await sim.room5(), "room 5 · Protect")
	assert_true(await sim.room6(), "crayon rocket")
	assert_true(await sim.room7(), "Scribble Beast")
	assert_true(sim.beast().is_calm(), "the beast is calmed")
	assert_true(sim.level.game_state.completed, "chapter complete")
	assert_eq(sim.level.game_state.respawns, 0, "a clean run")
	print("    playthrough time: %.1f s" % sim.level.game_state.elapsed)
