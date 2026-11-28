extends "res://tests/support/test_case.gd"
## Room 3, two-drawing juggle: three bridges in a row with only two colored at once.

const Sim = preload("res://tests/support/sim.gd")
const LevelData = preload("res://scripts/level/level_data.gd")


func test_room3_completed_with_inputs_and_juggle() -> void:
	var sim := Sim.new(self)
	sim.build()
	await sim.start_room(3)
	assert_true(await sim.room3(), "three bridges")
	assert_eq(sim.level.game_state.checkpoint, 5)
	assert_true(sim.drawing("caterpillar_2").is_outline(), "coloring the third faded the oldest")
	assert_false(sim.drawing("caterpillar_3").is_outline())
	assert_false(sim.drawing("caterpillar_4").is_outline())
	assert_eq(sim.player("p1").tool.rules.count(), 2)
	assert_eq(sim.level.game_state.respawns, 0)


func test_faded_bird_can_be_recolored_from_the_ledge() -> void:
	# No soft-lock: Wren on the plateau edge can color the bird resting at the bottom.
	var sim := Sim.new(self)
	sim.build()
	await sim.start_room(3)
	var bird := sim.drawing("bird")
	assert_true(bird.is_outline())
	var edge: float = LevelData.chapter_one()["plateau_edge"]
	await sim.walk_until(["p1"], "back", func(_id): return sim.z("p1") >= edge - 0.7)
	await sim.tap("p1_tool")
	assert_false(bird.is_outline(), "recolored from 6 m above")
