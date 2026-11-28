extends "res://tests/support/test_case.gd"
## Room 1, caterpillar bridge: sequence + timing, played with simulated input only.

const Sim = preload("res://tests/support/sim.gd")
const DrawingState = preload("res://scripts/core/drawing_state.gd")
const LevelData = preload("res://scripts/level/level_data.gd")


func test_room1_completed_with_inputs() -> void:
	var sim := Sim.new(self)
	sim.build()
	await sim.step(10)
	assert_true(await sim.room1(), "color, wake, freeze, cross")
	assert_eq(sim.level.game_state.checkpoint, 1, "both reached the room 2 checkpoint")
	assert_eq(sim.level.game_state.respawns, 0, "nobody fell in")


func test_colored_but_asleep_caterpillar_does_not_bridge() -> void:
	var sim := Sim.new(self)
	sim.build()
	await sim.step(10)
	var cat := sim.drawing("caterpillar_1")
	await sim.walk_to_z(["p1"], cat.tail.z + 1.0)
	await sim.tap("p1_tool")
	assert_false(cat.is_outline())
	await sim.step(180)
	assert_near(cat.length(), cat.CURLED_LENGTH, 0.001, "asleep: still curled up")
	assert_true(cat.head_z() > LevelData.chapter_one()["gaps"][0]["near"], "curled entirely on the near ledge")


## Freeze timing matters: an early freeze leaves a gap too wide even for the best jump off the head,
## while a late one makes a bridge. Sweeps freeze points during the stretch.
func test_freeze_timing_matters() -> void:
	var gap: Dictionary = LevelData.chapter_one()["gaps"][0]
	var results := {}
	for p in [0.15, 0.3, 0.45, 0.6, 0.75, 0.9]:
		var sim := Sim.new(self)
		sim.build()
		await sim.step(5)
		var cat := sim.drawing("caterpillar_1")
		cat.color()
		cat.toot()
		await sim.wait_until(func(): return cat.motion.progress() >= p, 300)
		cat.toot()
		assert_eq(cat.state.state, DrawingState.State.FROZEN)
		sim.player("p1").teleport(cat.tail + Vector3(-0.6, 0.7, -0.4))
		await sim.step(10)
		results[p] = await sim.best_solo_jump("p1", gap["far"])
		cleanup()
		await sim.step(2)
	print("    freeze point → crossed: %s" % results)
	assert_false(results[0.15], "an early freeze leaves the gap open")
	assert_false(results[0.3], "a third of the way is still too early")
	assert_true(results[0.75] and results[0.9], "a late freeze makes a bridge")
