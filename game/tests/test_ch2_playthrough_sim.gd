extends "res://tests/support/test_case.gd"
## Chapter 2 start to goal with simulated input only, plus "one player alone can't" checks.

const Ch2Sim = preload("res://tests/support/ch2_sim.gd")


func test_chapter2_start_to_goal() -> void:
	var sim := Ch2Sim.new(self)
	sim.build_ch2()
	await sim.step(10)
	assert_true(await sim.room1(), "room 1: cut the flap, strap it level, cross")
	assert_eq(sim.level.game_state.checkpoint, 1)
	assert_true(await sim.room2(), "room 2: lift up, zipline reels Ollie up")
	assert_true(sim.player("p2").global_position.y > 5.9, "Ollie is on the upper ledge")
	assert_true(await sim.room3(), "room 3: two relay legs")
	assert_true(await sim.room4(), "room 4: tape bridge, cut ramp, climb")
	assert_true(sim.level.game_state.completed, "both in the goal")
	assert_eq(sim.level.game_state.respawns, 0)
