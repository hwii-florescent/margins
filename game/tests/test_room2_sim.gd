extends "res://tests/support/test_case.gd"
## Room 2, bird elevator: hold & go. Ollie wakes and freezes the bird while riding it.

const Sim = preload("res://tests/support/sim.gd")
const DrawingState = preload("res://scripts/core/drawing_state.gd")


func test_room2_completed_with_inputs() -> void:
	var sim := Sim.new(self)
	sim.build()
	await sim.start_room(2)
	assert_true(await sim.room2(), "color the bird, ride it, freeze at the top, step off")
	assert_eq(sim.level.game_state.checkpoint, 2, "both reached the plateau")
	assert_true(sim.player("p1").global_position.y > 5.9)
	assert_true(sim.player("p2").global_position.y > 5.9)
	assert_eq(sim.level.game_state.respawns, 0)


func test_kazoo_freezes_the_ridden_bird_even_with_a_bridge_ahead() -> void:
	var sim := Sim.new(self)
	sim.build()
	await sim.start_room(2)
	var bird := sim.drawing("bird")
	var bridge := sim.drawing("caterpillar_2")
	bird.color()
	bridge.color()  # Wren colored the next bridge during the ride
	sim.player("p2").teleport(bird.low + Vector3(0.6, 0.4, 0))
	await sim.step(10)
	bird.toot()
	assert_true(await sim.wait_until(func(): return bird.motion.progress() >= 1.0, 600))
	await sim.tap("p2_tool")
	assert_eq(bird.state.state, DrawingState.State.FROZEN, "the ride froze")
	assert_eq(bridge.state.state, DrawingState.State.COLORED, "the bridge ahead stayed asleep")
