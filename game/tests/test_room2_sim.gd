extends "res://tests/support/test_case.gd"
## Room 2, bird elevator: hold & go. Ollie wakes and freezes the bird while riding it.

const Sim = preload("res://tests/support/sim.gd")


func test_room2_completed_with_inputs() -> void:
	var sim := Sim.new(self)
	sim.build()
	await sim.start_room(2)
	assert_true(await sim.room2(), "color the bird, ride it, freeze at the top, step off")
	assert_eq(sim.level.game_state.checkpoint, 2, "both reached the plateau")
	assert_true(sim.player("p1").global_position.y > 5.9)
	assert_true(sim.player("p2").global_position.y > 5.9)
	assert_eq(sim.level.game_state.respawns, 0)
