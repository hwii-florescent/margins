extends "res://tests/support/test_case.gd"
## Chapter 2 co-op checks: one player alone can't get past the flap bridge or up the counterweight lift.

const Ch2Sim = preload("res://tests/support/ch2_sim.gd")


func test_wren_alone_cannot_bridge_the_first_gap() -> void:
	var sim := Ch2Sim.new(self)
	sim.build_ch2()
	await sim.step(5)
	assert_true(await sim.walk_to_z(["p1"], -7.3))
	await sim.tap("p1_tool")
	await sim.tap("p1_tool")
	assert_eq(sim.tape().order.size(), 0, "no strip without a cut flap")
	assert_false(await sim.best_solo_jump("p1", -16.0), "jumped the 8 m gap")


func test_ollie_alone_cannot_cross_on_the_dangling_flap() -> void:
	var sim := Ch2Sim.new(self)
	sim.build_ch2()
	await sim.step(5)
	assert_true(await sim.walk_to_z(["p2"], -7.3))
	await sim.tap("p2_tool")
	assert_eq(sim.part("FlapBridge").state, "open")
	await sim.wait_until(sim.part("FlapBridge").is_settled, 120)
	assert_false(await sim.best_solo_jump("p2", -16.0), "crossed without the strap")


func test_ollie_cannot_ride_the_lift_he_cuts() -> void:
	# The rope is out of scissor reach from the lift; cut from the nearest spot, the lift is gone before he arrives.
	var sim := Ch2Sim.new(self)
	sim.build_ch2()
	await sim.step(5)
	await sim.start_checkpoint(1)
	var lift: Node = sim.part("Lift")
	sim.player("p2").teleport(Vector3(-3.0, 0.4, -38.4))
	await sim.step(10)
	assert_eq(sim.player("p2").standing_on, lift)
	for dir in ["back", "right", "back"]:
		await sim.face("p2", dir)
		await sim.tap("p2_tool")
	assert_false(lift.rising, "cut the rope from the lift")
	# nearest cutting spot: about 9 m from the rope, x 2.4 off its line
	sim.player("p2").teleport(Vector3(0.6, 0.1, -35.0))
	await sim.step(5)
	assert_true(await sim.walk_until(["p2"], "back", func(id): return sim.player("p2").tool.current_target(sim.player("p2")) != null))
	await sim.tap("p2_tool")
	assert_true(lift.rising, "cut from the nearest spot")
	Input.action_press("p2_left")   # run diagonally at the lift
	var under_lift := func(id): return sim.player(id).standing_on == lift or (sim.z(id) <= -37.0 and sim.x(id) <= -1.5)
	assert_true(await sim.walk_until(["p2"], "forward", under_lift, true, 240), "ran to the lift")
	Input.action_release("p2_left")
	var boarded: bool = sim.player("p2").standing_on == lift
	assert_false(boarded, "made it onto the rising lift")
