extends "res://tests/support/test_case.gd"
## Boss · the Scribble Beast: lamps shining together calm it; it knocks them over on a timer; the
## nightlight finale needs both tools; calm opens the gate to the goal.

const Sim = preload("res://tests/support/sim.gd")
const ScribbleBeast = preload("res://scripts/game/scribble_beast.gd")


func test_boss_beaten_with_inputs() -> void:
	var sim := Sim.new(self)
	sim.build()
	await sim.start_room(7)
	assert_true(await sim.room7(), "lamps, drowsy, nightlight, gate, goal")
	assert_true(sim.beast().is_calm())
	assert_true(sim.beast().knocks > 0, "the beast knocked lamps over along the way")
	assert_true(sim.level.game_state.completed)


func test_beast_knocks_over_the_oldest_lamp() -> void:
	var sim := Sim.new(self)
	sim.build()
	await sim.start_room(7)
	var a := sim.drawing("lamp_2")
	var b := sim.drawing("lamp_3")
	a.color()
	a.toot()
	await sim.step(30)
	b.color()
	b.toot()
	await sim.step(int(ScribbleBeast.KNOCK_INTERVAL * 60) - 20)
	assert_true(a.is_outline(), "the first-lit lamp fell")
	assert_true(b.is_shining(), "the other still shines")


func test_one_player_alone_cannot_calm_the_beast() -> void:
	# Wren colors both front lamps; without Ollie none shine, so the beast never grows drowsy.
	var sim := Sim.new(self)
	sim.build()
	await sim.start_room(7)
	var near: float = sim.LevelData.chapter_one()["arena"]["near"]
	await sim.walk_to_z(["p1"], near - sim.LevelData.ARENA_LAMP.y + 3.0)
	for name in ["lamp_2", "lamp_3"]:
		await sim.aim("p1", sim.drawing(name).aim_point())
		await sim.tap("p1_tool")
		assert_false(sim.drawing(name).is_outline(), name + " colored")
	await sim.step(600)
	assert_eq(sim.beast().phase, ScribbleBeast.Phase.ANGRY)
	assert_eq(sim.beast().calm_time, 0.0)
	assert_false(sim.drawing("nightlight").enabled, "no nightlight yet")


func test_gate_holds_until_the_beast_is_calm() -> void:
	var sim := Sim.new(self)
	sim.build()
	await sim.start_room(7)
	var near: float = sim.LevelData.chapter_one()["arena"]["near"]
	var gate_z: float = near - sim.LevelData.ARENA
	await sim.walk_to({"p1": Vector3(-0.6, sim.LevelData.HIGH, near - 17.0), "p2": Vector3(0.6, sim.LevelData.HIGH, near - 17.0)})
	await sim.walk_to_z(["p1", "p2"], gate_z - 3.0)
	assert_true(sim.z("p1") > gate_z, "the closed gate stops Wren")
	assert_false(sim.level.game_state.completed)
