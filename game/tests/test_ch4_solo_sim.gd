extends "res://tests/support/test_case.gd"
## Chapter 4 with one player alone, using the strongest solo chains (sim.solo_can_cross,
## sim.solo_can_go_around): no gap, gate or page end gives way without the other friend.

const Sim = preload("res://tests/support/sim.gd")
const Registry = preload("res://scripts/chapters/registry.gd")
const Ch4 = preload("res://scripts/chapters/ch4/build.gd")


func _sim() -> Sim:
	var sim := Sim.new(self)
	sim.level = own(Registry.build("ch4"))
	await sim.step(10)
	return sim


func test_ollie_alone_cannot_jump_the_rhythm_crossing() -> void:
	var sim := await _sim()
	assert_true(sim.level.by_name["beat_1"].solid and not sim.level.by_name["beat_2"].solid)
	assert_false(await sim.solo_can_cross("p2", Vector3(Ch4.LAMP_X, 0.1, Ch4.BEATS[0][0] - 0.2), Ch4.BEATS[0][1], Ch4.BEATS[2][0]),
		"the solid beats are too far apart for any solo chain")


func test_ollie_alone_cannot_get_round_the_ink_gate() -> void:
	var sim := await _sim()
	var start := Vector3(Ch4.WIDTH / 2.0 - 0.4, 0.1, Ch4.GATE_Z + 3.0)
	for edge_x in [Ch4.WIDTH / 2.0, Ch4.WIDTH / 2.0 + Ch4.OVERHANG]:
		assert_false(await sim.solo_can_go_around("p2", start, Ch4.GATE_Z + 0.3, Ch4.GATE_Z - 0.3, edge_x),
			"no jump round the ink gate's end at x = %.1f" % edge_x)
	assert_true(sim.level.by_name["ink_gate"].solid, "nobody clicked it")


func test_neither_alone_clears_the_light_gap() -> void:
	var sim := await _sim()
	assert_false(sim.level.by_name["ruler"].lit or sim.level.by_name["ink_bridge"].solid)
	assert_false(await sim.solo_can_cross("p1", Vector3(-2.5, 0.1, Ch4.GAP_NEAR + 3.0), Ch4.GAP_NEAR, Ch4.GAP_NEAR - Ch4.GAP),
		"Wren can't clear her gap without the shadow bridge")
	assert_false(await sim.solo_can_cross("p2", Vector3(Ch4.LAMP_X, 0.1, Ch4.GAP_NEAR + 3.0), Ch4.GAP_NEAR, Ch4.GAP_NEAR - Ch4.GAP),
		"Ollie can't clear his gap without the ink bridge")
