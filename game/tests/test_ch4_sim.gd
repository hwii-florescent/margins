extends "res://tests/support/test_case.gd"
## Chapter 4 played with simulated input only: start to goal, and each friend alone gets stuck.

const Sim = preload("res://tests/support/sim.gd")
const Registry = preload("res://scripts/chapters/registry.gd")
const Ch4 = preload("res://scripts/chapters/ch4/build.gd")

const BOTH := ["p1", "p2"]


## Sim helpers used here beyond the shared contract (step, tap, wait_until, walk_until, walk_to_z).
func _p(sim: Sim, id: String) -> CharacterBody3D:
	return sim.level.players[id]


func _z(sim: Sim, id: String) -> float:
	return _p(sim, id).global_position.z


## Runs `id` forward from where they stand, jumps at the last moment off the ledge (coyote) and
## glides. True only if they land at or past `far_edge` without respawning.
func _best_solo_jump(sim: Sim, id: String, far_edge: float) -> bool:
	var p := _p(sim, id)
	var respawns: int = sim.level.game_state.respawns
	var jumped := false
	var crossed := false
	Input.action_press(id + "_forward")
	for i in 400:
		if not jumped and not p.is_on_floor() and p.velocity.y <= 0.0:
			Input.action_press(id + "_jump")
			jumped = true
		if p.global_position.z <= far_edge and p.is_on_floor():
			crossed = true
			break
		if sim.level.game_state.respawns > respawns:
			break
		await sim.step(1)
	Input.action_release(id + "_forward")
	Input.action_release(id + "_jump")
	await sim.step(2)
	return crossed


func _sim() -> Sim:
	var sim := Sim.new(self)
	sim.level = own(Registry.build("ch4"))
	await sim.step(10)
	return sim


func _x(sim: Sim, id: String) -> float:
	return _p(sim, id).global_position.x


## Ollie walks to a lamp spot (right first, then forward) and turns to face the page.
func _to_lamp_spot(sim: Sim, spot: Vector3) -> bool:
	if _x(sim, "p2") < spot.x - 0.2:
		if not await sim.walk_until(["p2"], "right", func(id): return _x(sim, id) >= spot.x - 0.2):
			return false
	if not await sim.walk_to_z(["p2"], spot.z):
		return false
	await sim.tap("p2_left")
	return _p(sim, "p2").facing.x < -0.9


## Walks `id` forward until past `target_z` or they fall in. True only if they got across.
func _cross_or_fall(sim: Sim, id: String, target_z: float) -> bool:
	var respawns: int = sim.level.game_state.respawns
	await sim.walk_until([id], "forward", func(i): return _z(sim, i) <= target_z or sim.level.game_state.respawns > respawns)
	return sim.level.game_state.respawns == respawns and _z(sim, id) <= target_z


func test_chapter4_start_to_goal_with_inputs() -> void:
	var sim := await _sim()
	var lamp: Node = _p(sim, "p2").tool
	var by_name: Dictionary = sim.level.by_name

	# Room 1 · shadow stairs
	assert_true(await _to_lamp_spot(sim, Ch4.LAMP_SPOTS[0]), "Ollie on his lamp spot, facing the page")
	await sim.tap("p2_tool")
	assert_true(lamp.on, "lamp on")
	await sim.step(2)
	assert_true(by_name["pencil_1"].lit and by_name["pencil_4"].lit, "every pencil lit")
	assert_true(await sim.walk_to_z(["p1"], Ch4.CLIFF_NEAR - 1.0, true), "Wren climbs the shadow steps")
	assert_true(_p(sim, "p1").global_position.y > Ch4.CLIFF_TOP - 0.2, "she's on top of the cliff")
	await sim.tap("p1_tool")
	assert_false(by_name["ink_gate"].solid, "her click opens Ollie's ink gate")
	assert_true(await sim.walk_to_z(["p2"], Ch4.GATE_Z - 2.0), "Ollie walks through the gate")
	assert_true(await sim.walk_to_z(BOTH, -22.0), "both reach the room 2 checkpoint")
	assert_eq(sim.level.game_state.checkpoint, 1)

	# Room 2 · light gate
	assert_true(await _to_lamp_spot(sim, Ch4.LAMP_SPOTS[1]), "Ollie on the second lamp spot")
	assert_true(await sim.walk_to_z(["p1"], Ch4.GAP_NEAR + 1.0), "Wren at her gap")
	await sim.step(2)
	assert_false(by_name["ruler"].lit, "the solid light gate keeps the ruler dark")
	await sim.tap("p1_tool")
	assert_false(by_name["light_gate"].solid, "click: gate see-through")
	assert_true(by_name["ink_bridge"].solid, "the same click makes Ollie's ink bridge solid")
	await sim.step(2)
	assert_true(by_name["ruler"].lit, "light passes: the ruler's shadow bridges Wren's gap")
	assert_true(await sim.walk_to_z(["p1"], Ch4.GAP_NEAR - Ch4.GAP - 2.0), "Wren crosses on the shadow")
	assert_true(await sim.walk_to_z(["p2"], Ch4.GAP_NEAR - Ch4.GAP - 2.0), "Ollie crosses his ink bridge")
	assert_eq(sim.level.game_state.checkpoint, 2)

	# Room 3 · rhythm crossing
	assert_true(await _rhythm_crossing(sim), "Ollie jumps, Wren clicks, twice")
	assert_true(await sim.walk_to_z(BOTH, Ch4.GOAL_Z), "both walk to the goal")
	await sim.step(5)
	assert_true(sim.level.game_state.completed, "chapter complete")
	assert_eq(sim.level.game_state.respawns, 0, "nobody fell")


## Wren walks beside the beats; Ollie hops onto the first, then jumps twice and she clicks while
## he's in the air, so the next platform appears under him. Ends with Ollie on the far floor.
func _rhythm_crossing(sim: Sim) -> bool:
	var ollie := _p(sim, "p2")
	var beats: Array = ["beat_1", "beat_2", "beat_3"].map(func(n): return sim.level.by_name[n])
	if not (beats[0].solid and not beats[1].solid and beats[2].solid):
		return false
	if not await sim.walk_to_z(["p1"], (Ch4.BEATS[1][0] + Ch4.BEATS[1][1]) / 2.0):
		return false
	if not await sim.walk_to_z(["p2"], Ch4.RHYTHM_NEAR + 0.6):
		return false
	if not await sim.walk_to_z(["p2"], Ch4.BEATS[0][0] - 1.5, true):
		return false
	if not await sim.wait_until(func(): return ollie.is_on_floor(), 120):
		return false
	Input.action_press("p2_forward")
	for i in 2:
		var takeoff: float = Ch4.BEATS[i][1] + 0.4
		if not await sim.wait_until(func(): return _z(sim, "p2") <= takeoff and ollie.is_on_floor(), 200):
			return false
		Input.action_press("p2_jump")
		await sim.step(6)
		await sim.tap("p1_tool")  # Click! while he's in the air
		Input.action_release("p2_jump")
		if beats[i].solid or not beats[i + 1].solid:
			return false
		if not await sim.wait_until(func(): return ollie.is_on_floor(), 120):
			return false
	Input.action_release("p2_forward")
	return await sim.walk_to_z(["p2"], Ch4.RHYTHM_FAR - 1.0, true) and sim.level.game_state.respawns == 0


func test_ollie_alone_cannot_jump_the_rhythm_crossing() -> void:
	var sim := await _sim()
	_p(sim, "p2").teleport(Vector3(Ch4.LAMP_X, 0.1, Ch4.BEATS[0][0] - 0.5))
	await sim.step(10)
	assert_true(_p(sim, "p2").is_on_floor(), "on the first beat")
	assert_false(await _best_solo_jump(sim, "p2", Ch4.BEATS[2][0]), "solid beats are too far apart to jump between")


func test_wren_alone_cannot_climb_and_ollie_alone_cannot_pass_the_gate() -> void:
	var sim := await _sim()
	# Wren hops at the cliff for a while: without the lamp there are no steps.
	await sim.walk_until(["p1"], "forward", func(_id): return false, true, 300)
	assert_true(_p(sim, "p1").global_position.y < Ch4.STEP_RISE * 2.0, "no shadows, no climb")
	assert_true(_p(sim, "p1").global_position.z > Ch4.CLIFF_NEAR, "stuck below the cliff")
	# Ollie lights the pencils for nobody, then tries the gate.
	assert_true(await _to_lamp_spot(sim, Ch4.LAMP_SPOTS[0]))
	await sim.tap("p2_tool")
	assert_false(await sim.walk_to_z(["p2"], Ch4.GATE_Z - 2.0), "the solid ink gate stops Ollie")
	assert_true(_z(sim, "p2") > Ch4.GATE_Z, "he's still before the gate")


func test_each_alone_falls_at_the_light_gap() -> void:
	var sim := await _sim()
	sim.level.game_state.checkpoint = 1
	for id in BOTH:
		_p(sim, id).teleport(sim.level.game_state.checkpoints[1][id])
	await sim.step(10)
	# Wren clicks, but no lamp: no shadow bridge.
	await sim.walk_to_z(["p1"], Ch4.GAP_NEAR + 1.0)
	await sim.tap("p1_tool")
	assert_true(sim.level.by_name["ink_bridge"].solid)
	assert_false(await _cross_or_fall(sim, "p1", Ch4.GAP_NEAR - Ch4.GAP - 2.0), "Wren can't cross alone")
	assert_eq(sim.level.game_state.respawns, 1, "she fell in")
	# Reset the ink: Ollie alone, lamp on, his bridge see-through.
	await sim.tap("p1_tool")
	assert_false(sim.level.by_name["ink_bridge"].solid)
	assert_true(await _to_lamp_spot(sim, Ch4.LAMP_SPOTS[1]))
	await sim.tap("p2_tool")
	assert_false(await _cross_or_fall(sim, "p2", Ch4.GAP_NEAR - Ch4.GAP - 2.0), "Ollie can't cross alone")
	assert_eq(sim.level.game_state.respawns, 2, "he fell in")
