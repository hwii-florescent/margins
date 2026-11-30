extends "res://tests/support/test_case.gd"
## Chapter 3 tool rules: bubble limit, lifetime and drift; POW! charge, reach and launch.

const Ch3Sim = preload("res://tests/support/ch3_sim.gd")
const Bubble = preload("res://scripts/chapters/ch3/bubble.gd")
const PowGloves = preload("res://scripts/chapters/ch3/pow_gloves.gd")


func _level() -> Ch3Sim:
	var sim := Ch3Sim.new(self)
	sim.build_ch3()
	await sim.step(10)
	return sim


func test_a_fourth_bubble_pops_the_oldest() -> void:
	var sim: Ch3Sim = await _level()
	var speech: Node = sim.speech()
	var first: Node = speech.use(sim.player("p2"))
	for i in 3:
		await sim.step(10)
		assert_true(speech.use(sim.player("p2")) != null)
	assert_eq(speech.active_count(), 3, "max 3")
	assert_true(first.active and first.age < 0.1, "the oldest was popped and reused")


func test_bubble_drifts_up_and_pops_after_its_lifetime() -> void:
	var sim: Ch3Sim = await _level()
	var bubble: Node = sim.speech().use(sim.player("p2"))
	var y0: float = bubble.aim_point().y
	await sim.step(60)
	assert_near(bubble.aim_point().y - y0, Bubble.RISE, 0.05, "rises RISE m/s")
	await sim.step(int((Bubble.LIFETIME - 1.0) * 60.0) + 5)
	assert_false(bubble.active, "popped")


func test_no_shouting_in_the_air() -> void:
	var sim: Ch3Sim = await _level()
	Input.action_press("p2_jump")
	await sim.step(6)
	assert_false(sim.player("p2").is_on_floor())
	assert_eq(sim.speech().use(sim.player("p2")), null)


func test_charge_builds_while_held_and_sets_reach() -> void:
	var sim: Ch3Sim = await _level()
	var gloves: Node = sim.gloves()
	var got := []
	gloves.punched.connect(func(c, _hits): got.append(c))
	Input.action_press("p1_tool")
	await sim.step(30)
	assert_true(gloves.charging)
	assert_near(gloves.charge, 0.5, 0.06, "half a second is half charge")
	Input.action_release("p1_tool")
	await sim.step(2)
	assert_false(gloves.charging)
	assert_eq(got.size(), 1, "released = one punch")
	assert_near(PowGloves.reach(0.0), PowGloves.MIN_REACH, 0.001)
	assert_near(PowGloves.reach(1.0), PowGloves.MAX_REACH, 0.001)
	assert_true(PowGloves.speed(1.0) > PowGloves.speed(0.2))


func test_pow_launches_a_bubble_in_line_but_not_one_beside() -> void:
	var sim: Ch3Sim = await _level()
	var wren: Node = sim.player("p1")
	var speech: Node = sim.speech()
	var ahead: Node = speech.bubbles[0]
	var beside: Node = speech.bubbles[1]
	ahead.spawn(wren.global_position + Vector3(0, 0.4, -2.5))
	beside.spawn(wren.global_position + Vector3(3.0, 0.4, -2.5))
	await sim.charge_and_punch(30)
	assert_true(ahead.drift.z < -5.0, "flew forward")
	assert_eq(beside.drift, Vector3.ZERO)


func test_a_cannonball_sends_a_player_back_to_the_checkpoint() -> void:
	var sim: Ch3Sim = await _level()
	await sim.start_checkpoint(1)
	sim.level.by_name["Gate"].set_solid(false)
	sim.player("p1").teleport(Vector3(-2.5, 0.1, -47.0))   # stands in the cannon's lane
	await sim.wait_until(func(): return sim.level.game_state.respawns > 0, 400)
	assert_eq(sim.level.game_state.respawns, 1, "hit once")
	assert_near(sim.z("p1"), -41.0, 0.5, "back at the checkpoint")
