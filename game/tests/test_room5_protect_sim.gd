extends "res://tests/support/test_case.gd"
## Room 5 · Protect: Erasers knock players down unless Ollie keeps the lamp shining while they
## bridge the gap. Neither player can do it alone.

const Sim = preload("res://tests/support/sim.gd")


func test_room5_completed_with_inputs() -> void:
	var sim := Sim.new(self)
	sim.build()
	await sim.start_room(5)
	assert_true(await sim.room5(), "light the lamp, bridge, cross, nobody knocked down")
	assert_eq(sim.level.game_state.respawns, 0)
	assert_eq(sim.level.game_state.checkpoint, 7, "reached the rocket pad")


func test_erasers_knock_down_a_player_in_the_dark() -> void:
	var sim := Sim.new(self)
	sim.build()
	await sim.start_room(5)
	var cat := sim.drawing("caterpillar_5")
	var respawns: int = sim.level.game_state.respawns
	await sim.walk_to_z(["p1", "p2"], cat.tail.z + 1.0)
	# Two Erasers can knock both players down on the same tick; then both respawn at once (shared moves rule).
	var hit := func(): return sim.anyone_downed() or sim.level.game_state.respawns > respawns
	assert_true(await sim.wait_until(hit, 600), "an Eraser reached the players at the bridge")


func test_wren_alone_cannot_light_the_lamp() -> void:
	# Wren colors the lamp herself; without Ollie it never shines and the Erasers still come.
	var sim := Sim.new(self)
	sim.build()
	await sim.start_room(5)
	var lamp := sim.drawing("lamp_1")
	await sim.walk_to_z(["p1"], lamp.base.z + 3.0)
	await sim.tap("p1_tool")
	assert_false(lamp.is_outline(), "colored")
	assert_false(lamp.is_shining(), "asleep: no light")
	assert_true(await sim.wait_until(func(): return sim.anyone_downed(), 600), "the Erasers aren't scared of an asleep lamp")


func test_shining_lamp_keeps_erasers_away() -> void:
	var sim := Sim.new(self)
	sim.build()
	await sim.start_room(5)
	var lamp := sim.drawing("lamp_1")
	await sim.walk_to_z(["p1", "p2"], lamp.base.z + 3.0)
	await sim.tap("p1_tool")
	await sim.tap("p2_tool")
	assert_true(lamp.is_shining())
	await sim.tap("p2_tool")  # frozen keeps it shining
	assert_true(lamp.is_shining(), "frozen still shines")
	await sim.walk_to_z(["p1", "p2"], sim.drawing("caterpillar_5").tail.z + 1.0)
	await sim.step(480)
	assert_false(sim.anyone_downed(), "nobody knocked down in the light")
	for eraser in sim.level.get_node("Enemies").get_children():
		assert_true(eraser.is_scared(), eraser.name)
		assert_eq(eraser.knocks, 0)
