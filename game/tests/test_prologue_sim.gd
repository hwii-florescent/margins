extends "res://tests/support/test_case.gd"
## The Attic played with simulated input only, plus proof each room needs both players.

const Sim = preload("res://tests/support/sim.gd")
const Registry = preload("res://scripts/chapters/registry.gd")
const Prologue = preload("res://scripts/chapters/prologue/build.gd")

const BOTH := ["p1", "p2"]


func _start(sim) -> Node3D:
	sim.level = own(Registry.build("prologue"))
	await sim.step(10)
	return sim.level


func _prop(sim, name: String) -> Node:
	return sim.level.get_node("Props/" + name)


func _hold(ids: Array, action: String, on: bool) -> void:
	for id in ids:
		if on:
			Input.action_press(id + "_" + action)
		else:
			Input.action_release(id + "_" + action)


func _room1(sim) -> bool:
	var trunk: Node3D = _prop(sim, "Trunk")
	if not await sim.walk_to_z(BOTH, trunk.global_position.z + 0.95):
		return false
	_hold(BOTH, "grab", true)
	var at_ledge := func(_id): return trunk.global_position.z <= Prologue.LEDGE_Z + Prologue.TRUNK_SIZE.z / 2.0 + 0.05
	var pushed: bool = await sim.walk_until(BOTH, "forward", at_ledge)
	_hold(BOTH, "grab", false)
	if not pushed:
		return false
	return await sim.walk_until(BOTH, "forward", func(id): return sim.z(id) <= Prologue.LEDGE_Z - 1.0 and sim.player(id).is_on_floor(), true)


func _climb(sim, holder: String, climber: String) -> bool:
	_hold([holder], "grab", true)
	var up := func(_id): return sim.player(climber).global_position.y >= Prologue.UPPER_Y - 0.05 \
		and sim.z(climber) <= Prologue.WALL_Z - 0.4 and sim.player(climber).is_on_floor()
	var ok: bool = await sim.walk_until([climber], "forward", up, false, 600)
	_hold([holder], "grab", false)
	return ok


func _room2(sim) -> bool:
	if not await sim.walk_to_z(BOTH, Prologue.WALL_Z + 1.0):
		return false
	if not await _climb(sim, "p2", "p1"):  # Ollie holds the base, Wren climbs
		return false
	return await _climb(sim, "p1", "p2")   # Wren holds the top, Ollie climbs


## Wren runs and jumps from each edge in turn (stone to stone) until she's on the far side.
func _cross_stones(sim, id: String) -> bool:
	var d := Prologue.data()
	var edges := [Prologue.PIT_NEAR]
	for s in d["stones"]:
		edges.append(s["far"])
	var p: CharacterBody3D = sim.player(id)
	var respawns: int = sim.level.game_state.respawns
	var ok := false
	Input.action_press(id + "_forward")
	for i in 600:
		Input.action_release(id + "_jump")
		var next := edges.filter(func(e): return e < p.global_position.z + 0.5)
		if p.is_on_floor() and not next.is_empty() and p.global_position.z <= next[0] + 0.35:
			Input.action_press(id + "_jump")
		if p.global_position.z <= d["pit_far"] - 1.0 and p.is_on_floor():
			ok = true
			break
		if sim.level.game_state.respawns > respawns:
			break
		await sim.step(1)
	Input.action_release(id + "_forward")
	Input.action_release(id + "_jump")
	return ok


func _room3(sim) -> bool:
	var d := Prologue.data()
	var lamp: Node3D = _prop(sim, "Lamp")
	if not await sim.walk_to_z(["p2"], lamp.global_position.z + 0.5):
		return false
	await sim.tap("p2_grab")
	if sim.player("p2").carrying != lamp:
		return false
	if not await sim.walk_to_z(["p2"], Prologue.PIT_NEAR + 0.6):
		return false
	if not _prop(sim, "Stone3").solid:
		return false
	if not await _cross_stones(sim, "p1"):
		return false
	if not await sim.walk_to_z(["p1"], d["plate"].z):
		return false
	if not _prop(sim, "Bridge").solid:
		return false
	return await sim.walk_to_z(BOTH, d["goal"]["center"].z)


func test_prologue_start_to_goal_with_inputs() -> void:
	var sim := Sim.new(self)
	var level := await _start(sim)
	assert_eq(level.id, "prologue")
	assert_true(await _room1(sim), "room 1: push the trunk together and climb it")
	assert_eq(level.game_state.checkpoint, 1)
	assert_true(await _room2(sim), "room 2: hold the ladder for each other")
	assert_eq(level.game_state.checkpoint, 2)
	assert_true(await _room3(sim), "room 3: light the way, hit the switch, cross")
	await sim.step(5)
	assert_true(level.game_state.completed, "both at the attic window")
	assert_eq(level.game_state.respawns, 0)


func test_alone_the_trunk_wont_move_and_the_ledge_is_out_of_reach() -> void:
	var sim := Sim.new(self)
	var level := await _start(sim)
	var trunk: Node3D = _prop(sim, "Trunk")
	var z0 := trunk.global_position.z
	assert_true(await sim.walk_to_z(["p1"], z0 + 0.95))
	_hold(["p1"], "grab", true)
	await sim.walk_until(["p1"], "forward", func(_id): return false, false, 180)
	_hold(["p1"], "grab", false)
	assert_near(trunk.global_position.z, z0, 0.05, "one player can't move the trunk")
	# Hop, dash and glide off the trunk where it stands: never reaches the ledge.
	sim.player("p1").teleport(Vector3(-0.6, Prologue.TRUNK_SIZE.y + 0.1, z0))
	await sim.step(10)
	var p: CharacterBody3D = sim.player("p1")
	var best_y := -INF
	Input.action_press("p1_forward")
	for i in 240:
		if i == 2:
			Input.action_press("p1_jump")
		if i > 2 and p.velocity.y <= 0.0 and not p.is_on_floor():
			Input.action_press("p1_dash")
		if p.global_position.z <= Prologue.LEDGE_Z:
			best_y = maxf(best_y, p.global_position.y)
		await sim.step(1)
	_hold(["p1"], "forward", false)
	_hold(["p1"], "jump", false)
	_hold(["p1"], "dash", false)
	assert_true(best_y < Prologue.LEDGE_Y - 0.1, "reached the ledge alone (y %.2f)" % best_y)
	assert_eq(level.game_state.checkpoint, 0)
	# Hopping at the ledge face from the floor doesn't make it either.
	await sim.walk_until(["p1"], "forward", func(_id): return false, true, 120)
	assert_true(p.global_position.y < Prologue.LEDGE_Y - 0.1, "jumped the ledge alone")


func test_alone_the_ladder_cant_be_climbed() -> void:
	var sim := Sim.new(self)
	var level := await _start(sim)
	var p: CharacterBody3D = sim.player("p1")
	p.teleport(Vector3(-0.6, Prologue.LEDGE_Y + 0.1, Prologue.WALL_Z + 1.0))
	await sim.step(10)
	await sim.walk_until(["p1"], "forward", func(_id): return false, true, 180)
	assert_true(p.global_position.y < Prologue.LEDGE_Y + 1.3, "climbed alone (y %.2f)" % p.global_position.y)
	# Holding grab herself doesn't count either.
	_hold(["p1"], "grab", true)
	await sim.walk_until(["p1"], "forward", func(_id): return false, false, 120)
	_hold(["p1"], "grab", false)
	assert_true(p.global_position.y < Prologue.LEDGE_Y + 0.2, "self-held ladder")
	# Ollie holding grab far away (at the start) doesn't hold the ladder.
	_hold(["p2"], "grab", true)
	await sim.walk_until(["p1"], "forward", func(_id): return false, false, 120)
	_hold(["p2"], "grab", false)
	assert_true(p.global_position.y < Prologue.LEDGE_Y + 0.2, "held from afar")
	assert_true(level.game_state.checkpoint < 2)


func test_alone_the_dark_path_cant_be_crossed() -> void:
	var sim := Sim.new(self)
	var level := await _start(sim)
	var d := Prologue.data()
	for id in BOTH:
		sim.player(id).teleport(level.game_state.checkpoints[2][id])
	level.game_state.checkpoint = 2
	await sim.step(10)
	var lamp: Node3D = _prop(sim, "Lamp")
	var stones: Array = d["stones"].map(func(_s): return null)
	for i in stones.size():
		stones[i] = _prop(sim, "Stone%d" % (i + 1))
	assert_true(stones.all(func(s): return not s.solid), "dark: the path isn't there")
	# Wren takes the lamp: the path appears, but hands full she can't jump.
	assert_true(await sim.walk_to_z(["p2"], lamp.global_position.z + 0.5))
	await sim.tap("p2_grab")
	assert_eq(sim.player("p2").carrying, lamp)
	assert_true(await sim.walk_to_z(["p2"], Prologue.PIT_NEAR + 0.6))
	assert_true(stones.all(func(s): return s.solid), "lit from the edge: the path appears")
	var respawns: int = level.game_state.respawns
	assert_true(await sim.walk_until(["p2"], "forward", func(_id): return level.game_state.respawns > respawns, true, 300),
		"carrying the lamp she walks off the edge instead of jumping")
	# Back at the checkpoint, still holding it. Thrown ahead, the lamp goes dark.
	await sim.step(10)
	assert_eq(sim.player("p2").carrying, lamp)
	await sim.tap("p2_grab")
	await sim.step(5)
	assert_false(lamp.is_lit(), "a thrown lamp doesn't shine")
	assert_true(stones.all(func(s): return not s.solid))
	assert_false(_prop(sim, "Bridge").solid)
	assert_false(level.game_state.completed)


func test_a_trunk_pushed_off_the_floor_comes_back() -> void:
	var sim := Sim.new(self)
	await _start(sim)
	var trunk: Node3D = _prop(sim, "Trunk")
	var home := trunk.global_position
	sim.player("p1").teleport(Vector3(home.x - 1.6, 0.1, home.z + 0.5))
	sim.player("p2").teleport(Vector3(home.x - 1.6, 0.1, home.z - 0.5))
	await sim.step(20)
	_hold(BOTH, "grab", true)
	_hold(BOTH, "right", true)
	var fell := func(): return trunk.global_position.y < -2.0
	var pushed_off: bool = await sim.wait_until(fell, 600)
	_hold(BOTH, "grab", false)
	_hold(BOTH, "right", false)
	assert_true(pushed_off, "both players pushed the trunk off the side")
	var back := func(): return trunk.global_position.distance_to(home) < 0.3
	assert_true(await sim.wait_until(back, 300), "the trunk is back where it started")
