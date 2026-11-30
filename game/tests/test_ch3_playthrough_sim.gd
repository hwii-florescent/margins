extends "res://tests/support/test_case.gd"
## Chapter 3 start to goal with simulated input only, plus "one player alone can't" checks.

const Ch3Sim = preload("res://tests/support/ch3_sim.gd")


func test_chapter3_start_to_goal() -> void:
	var sim := Ch3Sim.new(self)
	sim.build_ch3()
	await sim.step(10)
	assert_true(await sim.ferry(), "room 1: Wren POWs Ollie's bubble across, he drops the bridge")
	assert_true(await sim.stairs(), "room 2: Wren climbs bubbles and rings the bell")
	assert_eq(sim.level.game_state.checkpoint, 1)
	assert_true(await sim.return_to_sender(), "room 3: a caught cannonball POWed back sinks the ship")
	assert_true(sim.level.game_state.completed, "both in the goal")
	assert_eq(sim.level.game_state.respawns, 0)


func test_ollie_alone_cannot_cross_the_gutter() -> void:
	var sim := Ch3Sim.new(self)
	sim.build_ch3()
	await sim.step(10)
	assert_true(await sim.walk_to_z(["p2"], -7.3))
	await sim.tap("p2_tool")
	var bubble: Node3D = sim.speech().bubbles[0]
	assert_true(await sim.hop_onto(["p2"], bubble, bubble), "rides his bubble")
	assert_eq(sim.speech().use(sim.player("p2")), null, "can't shout from a bubble")
	await sim.wait_until(func(): return bubble.age >= 5.0, 400)
	assert_false(await sim.best_solo_jump("p2", -22.0), "jumped and glided off the risen bubble across the gutter")


func test_wren_alone_cannot_ring_the_bell() -> void:
	var sim := Ch3Sim.new(self)
	sim.build_ch3()
	await sim.step(10)
	var wren := sim.player("p1")
	wren.teleport(Vector3(-3.0, 0.1, -30.0))
	await sim.step(10)
	await sim.face("p1", "forward")
	Input.action_press("p1_tool")
	await sim.step(62)
	Input.action_press("p1_jump")
	await sim.step(3)
	await sim.wait_until(func(): return wren.velocity.y <= 0.0, 60)
	Input.action_release("p1_tool")
	await sim.step(3)
	Input.action_release("p1_jump")
	assert_false(sim.level.by_name["Bell"].rung, "a jumping full-charge punch rang the high bell")
	assert_true(sim.level.by_name["Gate"].solid)


func test_ollie_alone_cannot_sink_the_ship() -> void:
	var sim := Ch3Sim.new(self)
	sim.build_ch3()
	await sim.step(10)
	await sim.start_checkpoint(1)
	sim.level.by_name["Gate"].set_solid(false)
	var cannon: Node = sim.level.by_name["Cannon"]
	sim.player("p1").teleport(Vector3(3.0, 0.1, -35.0))   # Wren stays out of it
	sim.player("p2").teleport(Vector3(-0.9, 0.1, -45.6))
	await sim.step(5)
	await sim.face("p2", "left")
	var bubble: Node3D = sim.speech().use(sim.player("p2"))
	assert_true(await sim.wait_until(func(): return cannon.ball_state == "caught", 400), "caught a ball")
	await sim.wait_until(func(): return not bubble.active, 400)
	assert_false(cannon.is_sunk, "sank the ship without a POW")
	assert_true(sim.level.by_name["Hull"].solid)
