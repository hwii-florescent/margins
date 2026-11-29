extends "res://tests/support/test_case.gd"
## Room 4, rain-cloud flower stairs: the overhead cloud is woken with the kazoo; rain grows the stairs.

const Sim = preload("res://tests/support/sim.gd")


func test_room4_completed_with_inputs() -> void:
	var sim := Sim.new(self)
	sim.build()
	await sim.start_room(4)
	assert_true(await sim.room4(), "color, wake, grow, climb")
	assert_true(sim.level.game_state.completed, "both players in the goal")
	assert_eq(sim.level.game_state.respawns, 0)


func test_freezing_the_cloud_stops_growth() -> void:
	var sim := Sim.new(self)
	sim.build()
	await sim.start_room(4)
	var cloud := sim.drawing("cloud")
	await sim.walk_to_z(["p1", "p2"], cloud.position.z + 6.0)
	await sim.tap("p1_tool")
	await sim.tap("p2_tool")
	assert_true(cloud.is_raining())
	await sim.step(60)
	await sim.tap("p2_tool")
	assert_false(cloud.is_raining(), "frozen")
	var tallest: Node = sim.level.flowers[3]
	var height_when_frozen: float = tallest.height
	assert_true(height_when_frozen < tallest.max_height, "still growing when frozen")
	await sim.step(60)
	assert_near(tallest.height, height_when_frozen, 0.0001, "no growth while frozen")
