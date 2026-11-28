extends "res://tests/support/test_case.gd"
## Room 1, caterpillar bridge: sequence + timing, played with simulated input only.

const Sim = preload("res://tests/support/sim.gd")
const DrawingState = preload("res://scripts/core/drawing_state.gd")
const Motion = preload("res://scripts/core/motion.gd")
const LevelData = preload("res://scripts/level/level_data.gd")


func test_room1_completed_with_inputs() -> void:
	var sim := Sim.new(self)
	sim.build()
	await sim.step(10)
	assert_true(await sim.room1(), "color, wake, freeze, cross")
	assert_eq(sim.level.game_state.checkpoint, 1, "both reached the room 2 checkpoint")
	assert_eq(sim.level.game_state.respawns, 0, "nobody fell in")


func test_freezing_too_early_leaves_the_gap_open() -> void:
	var sim := Sim.new(self)
	sim.build()
	await sim.step(10)
	var cat := sim.drawing("caterpillar_1")
	await sim.walk_to_z(["p1", "p2"], -6.5)
	await sim.tap("p1_tool")
	await sim.tap("p2_tool")
	assert_true(await sim.wait_until(func(): return cat.motion.progress() >= 0.45, 300))
	await sim.tap("p2_tool")
	assert_eq(cat.state.state, DrawingState.State.FROZEN)
	assert_true(cat.head_z() > -16.0, "a half-stretched caterpillar doesn't reach the far side")
	# Wren hops onto it, then walks off the end: she lands in lava.
	await sim.walk_until(["p1"], "forward", func(_id): return sim.player("p1").standing_on == cat, true)
	await sim.walk_until(["p1"], "forward", func(_id): return sim.level.game_state.respawns > 0)
	assert_eq(sim.level.game_state.respawns, 1)
	assert_eq(sim.level.game_state.checkpoint, 0)


func test_colored_but_asleep_caterpillar_does_not_bridge() -> void:
	var sim := Sim.new(self)
	sim.build()
	await sim.step(10)
	var cat := sim.drawing("caterpillar_1")
	await sim.walk_to_z(["p1"], -6.5)
	await sim.tap("p1_tool")
	assert_false(cat.is_outline())
	await sim.step(180)
	assert_near(cat.length(), 1.2, 0.001, "asleep: still curled up")


func test_freeze_window_is_at_least_60_frames() -> void:
	# The bridge works when its head rests ≥ 0.3 m on the far side (far edge at z = -16).
	var cat_motion := Motion.new(1.6, 1.2, 1.6, 0.6)
	var full: float = LevelData.TAIL_INSET + LevelData.GAP + LevelData.OVERHANG
	var tail_z := -8.0 + LevelData.TAIL_INSET
	var frames_ok := 0
	var frames := int(cat_motion.period() * 60.0)
	for i in frames:
		cat_motion.advance(1.0 / 60.0)
		var head := tail_z - lerpf(1.2, full, cat_motion.progress())
		if head <= -16.3:
			frames_ok += 1
	assert_true(frames_ok >= 60, "freeze window is %d frames" % frames_ok)
