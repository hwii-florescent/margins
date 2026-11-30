extends RefCounted
## Drives a built level with simulated controller input only (Input.action_press/release),
## stepping fixed physics frames. Room routines play each room the way two players would.

const LevelBuilder = preload("res://scripts/level/level_builder.gd")
const LevelData = preload("res://scripts/level/level_data.gd")
const DrawingState = preload("res://scripts/core/drawing_state.gd")
const Rocket = preload("res://scripts/game/rocket.gd")
const ScribbleBeast = preload("res://scripts/game/scribble_beast.gd")

const BOTH := ["p1", "p2"]

var test: Node
var level: Node3D


func _init(test_: Node) -> void:
	test = test_


func build() -> Node3D:
	level = test.own(LevelBuilder.build())
	return level


func player(id: String) -> CharacterBody3D:
	return level.players[id]


func drawing(name: String) -> Node:
	return level.by_name[name]


func z(id: String) -> float:
	return player(id).global_position.z


func step(frames: int) -> void:
	await test.wait_physics_frames(frames)


func tap(action: String) -> void:
	Input.action_press(action)
	await step(2)
	Input.action_release(action)
	await step(2)


## Moves both players to a room's starting checkpoint (setup only; the room itself is played with input).
func start_room(room: int) -> void:
	var index: int = LevelData.chapter_one()["room_checkpoint"][room]
	level.game_state.checkpoint = index
	for id in BOTH:
		player(id).teleport(level.game_state.checkpoints[index][id])
	await step(10)


func wait_until(condition: Callable, max_frames := 600) -> bool:
	for i in max_frames:
		if condition.call():
			return true
		await step(1)
	return condition.call()


## Holds `direction` ("forward"/"back"/...) for each player until `done.call(id)` is true.
## With hop, players tap jump whenever they're on the floor (no gliding).
func walk_until(ids: Array, direction: String, done: Callable, hop := false, max_frames := 900) -> bool:
	var finished := {}
	var jump_held := {}
	for id in ids:
		Input.action_press(id + "_" + direction)
	for i in max_frames:
		for id in ids:
			if finished.has(id):
				continue
			if done.call(id):
				finished[id] = true
				Input.action_release(id + "_" + direction)
				Input.action_release(id + "_jump")
			elif hop:
				if jump_held.get(id, false):
					Input.action_release(id + "_jump")
					jump_held[id] = false
				elif player(id).is_on_floor():
					Input.action_press(id + "_jump")
					jump_held[id] = true
		if finished.size() == ids.size():
			await step(20)  # settle
			return true
		await step(1)
	for id in ids:
		Input.action_release(id + "_" + direction)
		Input.action_release(id + "_jump")
	return false


func walk_to_z(ids: Array, target_z: float, hop := false) -> bool:
	return await walk_until(ids, "forward", func(id): return z(id) <= target_z, hop)


## Walks each player in `targets` ({id: Vector3}) straight toward their point on the analog
## stick until all are within 0.25 m (x/z only).
func walk_to(targets: Dictionary, max_frames := 900) -> bool:
	for i in max_frames:
		var done := true
		for id in targets:
			_release_moves(id)
			var to: Vector3 = targets[id] - player(id).global_position
			var flat := Vector2(to.x, to.z)
			if flat.length() > 0.25:
				done = false
				_press_dir(id, flat.normalized())
		if done:
			await step(20)
			return true
		await step(1)
	for id in targets:
		_release_moves(id)
	return false


## Turns `id` to face `point` with a short nudge of the stick (moves them a few centimeters).
func aim(id: String, point: Vector3) -> void:
	var to := point - player(id).global_position
	_press_dir(id, Vector2(to.x, to.z).normalized())
	await step(2)
	_release_moves(id)
	await step(2)


func _press_dir(id: String, d: Vector2) -> void:
	if d.x > 0.0:
		Input.action_press(id + "_right", d.x)
	elif d.x < 0.0:
		Input.action_press(id + "_left", -d.x)
	if d.y < 0.0:
		Input.action_press(id + "_forward", -d.y)
	elif d.y > 0.0:
		Input.action_press(id + "_back", d.y)


func _release_moves(id: String) -> void:
	for dir in ["left", "right", "forward", "back"]:
		Input.action_release(id + "_" + dir)


func anyone_downed() -> bool:
	return level.players.values().any(func(p): return p.downed)


## Color → wake → freeze at full length → both cross to `land_z`.
func bridge(caterpillar_name: String, land_z: float) -> bool:
	var cat := drawing(caterpillar_name)
	if not await walk_to_z(BOTH, cat.tail.z + 1.0):
		return false
	await tap("p1_tool")
	if cat.is_outline():
		return false
	await tap("p2_tool")
	if not cat.state.is_moving():
		return false
	if not await wait_until(func(): return cat.motion.progress() >= 0.97, 300):
		return false
	await tap("p2_tool")
	if cat.state.state != DrawingState.State.FROZEN:
		return false
	return await walk_to_z(BOTH, land_z, true)


func spawn_z(checkpoint: int) -> float:
	return level.game_state.checkpoints[checkpoint]["p1"].z


func room1() -> bool:
	return await bridge("caterpillar_1", spawn_z(1))


func room2() -> bool:
	var bird := drawing("bird")
	if not await walk_to_z(BOTH, bird.low.z + 2.6):
		return false
	await tap("p1_tool")
	if bird.is_outline():
		return false
	# Both hop onto the bird; Ollie wakes it from on board.
	var aboard := func(id): return player(id).standing_on == bird
	if not await walk_until(BOTH, "forward", aboard, true):
		return false
	await tap("p2_tool")
	if not bird.state.is_moving():
		return false
	if not await wait_until(func(): return bird.motion.progress() >= 1.0, 600):
		return false
	await tap("p2_tool")  # freeze at the top (standing-on rule)
	if bird.state.state != DrawingState.State.FROZEN:
		return false
	return await walk_to_z(BOTH, spawn_z(2))


func room3() -> bool:
	if not await bridge("caterpillar_2", spawn_z(3)):
		return false
	if not await bridge("caterpillar_3", spawn_z(4)):
		return false
	return await bridge("caterpillar_4", spawn_z(5))


func room4() -> bool:
	var cloud := drawing("cloud")
	if not await walk_to_z(BOTH, cloud.position.z + 6.0):
		return false
	await tap("p1_tool")
	if cloud.is_outline():
		return false
	await tap("p2_tool")
	if not cloud.is_raining():
		return false
	var grown := func(): return level.flowers.all(func(f): return f.is_fully_grown())
	if not await wait_until(grown, 900):
		return false
	if not await walk_to_z(BOTH, LevelData.chapter_one()["ledge_z"], true):
		return false
	return BOTH.all(func(id): return player(id).global_position.y > LevelData.HIGH - 0.5)


## Room 5 · Protect: light the lamp (the Erasers hide), then bridge the gap to the rocket pad.
func room5() -> bool:
	var lamp := drawing("lamp_1")
	if not await walk_to_z(BOTH, lamp.base.z + 3.0):
		return false
	await tap("p1_tool")
	if lamp.is_outline():
		return false
	await tap("p2_tool")
	if not lamp.is_shining():
		return false
	if not await bridge("caterpillar_5", spawn_z(7)):
		return false
	return not anyone_downed()


func rocket() -> Node:
	return level.get_node("SetPiece/Rocket")


func beast() -> Node:
	return level.get_node("Boss/ScribbleBeast")


## Set piece · crayon rocket: board, then at every ring Wren colors the part and Ollie fires the
## booster; walk off onto the arena after landing.
func room6() -> bool:
	var r := rocket()
	if not await walk_to_z(BOTH, r.path[0].z + 1.0):
		return false
	if not await wait_until(func(): return r.phase == Rocket.Phase.FLYING, 120):
		return false
	if not await fly_rings(r.ring_count()):
		return false
	if not await wait_until(func(): return r.phase == Rocket.Phase.LANDED, 900):
		return false
	return await walk_to_z(BOTH, spawn_z(8))


## Plays `count` rings of a flight in progress. False on a miss.
func fly_rings(count: int) -> bool:
	var r := rocket()
	var misses: int = r.misses
	for i in count:
		var part: Node = r.parts[i]
		if not await wait_until(func(): return part.enabled, 300):
			return false
		await tap("p1_tool")
		if not await wait_until(func(): return r.booster.enabled, 30):
			return false
		await tap("p2_tool")
		if not r.booster.is_firing():
			return false
		if not await wait_until(func(): return r.leg > i or r.misses > misses, 900):
			return false
		if r.misses > misses:
			return false
	return true


## Boss · the Scribble Beast: keep both front lamps shining (relighting what it knocks over) until
## it is drowsy, walk around it to the nightlight, color and wake it, then walk through the gate.
func room7() -> bool:
	var b := beast()
	var near: float = LevelData.chapter_one()["arena"]["near"]
	if not await walk_to_z(BOTH, near - LevelData.ARENA_LAMP.y + 3.0):
		return false
	var front := [drawing("lamp_2"), drawing("lamp_3")]
	for i in 1800:
		if b.phase != ScribbleBeast.Phase.ANGRY:
			break
		for lamp in front:
			if lamp.is_outline():
				await aim("p1", lamp.aim_point())
				await tap("p1_tool")
			elif not lamp.is_shining():
				await aim("p2", lamp.aim_point())
				await tap("p2_tool")
		await step(1)
	if b.phase != ScribbleBeast.Phase.DROWSY:
		return false
	var nightlight := drawing("nightlight")
	for waypoint in [[-4.5, -3.3, -5.0], [-4.5, -3.3, -13.0], [-2.4, -1.2, -13.0]]:
		if not await walk_to({"p1": Vector3(waypoint[0], LevelData.HIGH, near + waypoint[2]),
				"p2": Vector3(waypoint[1], LevelData.HIGH, near + waypoint[2])}):
			return false
	await aim("p1", nightlight.aim_point())
	await tap("p1_tool")
	if nightlight.is_outline():
		return false
	await aim("p2", nightlight.aim_point())
	await tap("p2_tool")
	if not await wait_until(func(): return b.is_calm(), 30):
		return false
	var goal_z: float = LevelData.chapter_one()["goal_z"]
	for waypoint in [[-2.4, -1.2, near - 17.0], [-0.6, 0.6, goal_z]]:
		if not await walk_to({"p1": Vector3(waypoint[0], LevelData.HIGH, waypoint[2]),
				"p2": Vector3(waypoint[1], LevelData.HIGH, waypoint[2])}):
			return false
	return level.game_state.completed


## Runs `id` forward from where they stand and makes the best solo jump. Returns true if they
## landed on the far side of the gap at `far_edge` without respawning.
func best_solo_jump(id: String, far_edge: float) -> bool:
	var p: CharacterBody3D = player(id)
	var respawns: int = level.game_state.respawns
	var jumped := false
	var crossed := false
	Input.action_press(id + "_forward")
	for i in 400:
		if not jumped and not p.is_on_floor() and p.velocity.y <= 0.0:
			Input.action_press(id + "_jump")  # coyote jump at the last moment, held to glide
			jumped = true
		if p.global_position.z <= far_edge and p.is_on_floor():
			crossed = true
			break
		if level.game_state.respawns > respawns:
			break
		await step(1)
	Input.action_release(id + "_forward")
	Input.action_release(id + "_jump")
	await step(2)
	return crossed


## One player's strongest tries at crossing a gap alone, running toward -z from `start`: run off the edge, coyote
## jump on the last frames and glide, with the air dash fired at several delays after the jump (a late one, deep in
## the glide, reaches farthest); then a ground dash just before `near_edge` with two jump timings (that spends
## the air dash). The chains are listed in SOLO_TRIES. True when any try ends standing at z <= far_edge. A try that drops below both
## floors stops early.
func solo_can_cross(id: String, start: Vector3, near_edge: float, far_edge: float, floor_y := 0.0) -> bool:
	for t in SOLO_TRIES:
		if await _solo_try(id, start, near_edge, far_edge, floor_y, t[0], t[1], t[2]):
			return true
	return false


## The solo chains every gap check tries: [ground dash offset before the edge or null, jump frames after leaving
## (-1: when the ground dash ends), air dash frames after the jump]. 0.3 m is the best ground-dash offset in sweeps
## of 0-1.4 m, and that chain is still about 1.2 m short of the late air dash.
const SOLO_TRIES := [
	[null, 6, 0], [null, 6, 25], [null, 6, 40], [null, 6, 60], [null, 6, 80],
	[0.3, -1, 0], [0.3, 6, 0],
]


func _solo_try(id: String, start: Vector3, near_edge: float, far_edge: float, floor_y: float, dash_at, jump_delay: int, air_dash_delay := 0) -> bool:
	var p: CharacterBody3D = player(id)
	p.teleport(start)
	await step(30)
	var ground_dashed := false
	var left := -1
	var jumped := -1  ## frame of the jump
	var dash_down := false
	var crossed := false
	Input.action_press(id + "_forward")
	for i in 500:
		var z := p.global_position.z
		if dash_down:
			Input.action_release(id + "_dash")
			dash_down = false
		elif dash_at != null and not ground_dashed and p.is_on_floor() and z <= near_edge + dash_at:
			Input.action_press(id + "_dash")
			dash_down = true
			ground_dashed = true
		elif jumped >= 0 and i - jumped >= air_dash_delay and not p.is_dashing():
			Input.action_press(id + "_dash")  # air dash, if the rules still allow one
			dash_down = true
		if left < 0 and not p.is_on_floor() and z < near_edge + 0.5:
			left = i
		if left >= 0 and jumped < 0 and ((jump_delay < 0 and ground_dashed and not p.is_dashing()) or (jump_delay >= 0 and i - left >= jump_delay)):
			Input.action_press(id + "_jump")  # held: glide
			jumped = i
		if left >= 0 and i - left > 3 and p.is_on_floor():
			crossed = z <= far_edge
			break
		if p.global_position.y < minf(start.y, floor_y) - 3.0:
			break
		await step(1)
	for a in ["_forward", "_jump", "_dash"]:
		Input.action_release(id + a)
	await step(2)
	return crossed


## One player's tries at getting past a wall alone by jumping around its open end at x = edge_x (sign picks the
## side): run toward -z from `start`, jump at near_z + an offset while steering out past the edge, go past
## far_z, steer back in. True when any try ends standing past the wall at about the start height.
func solo_can_go_around(id: String, start: Vector3, near_z: float, far_z: float, edge_x: float) -> bool:
	var out := id + ("_right" if edge_x > 0.0 else "_left")
	var back := id + ("_left" if edge_x > 0.0 else "_right")
	for jump_off in [0.6, 1.0, 1.4, 1.8]:
		for glide in [false, true]:
			var p: CharacterBody3D = player(id)
			p.teleport(start)
			await step(30)
			var phase := 0
			Input.action_press(id + "_forward")
			for i in 300:
				var z := p.global_position.z
				var past_edge := absf(p.global_position.x) >= absf(edge_x) + 0.45
				if phase == 0 and z <= near_z + jump_off:
					Input.action_press(id + "_jump")
					Input.action_press(out)
					phase = 1
				elif phase == 1 and past_edge:
					Input.action_release(out)
					phase = 2
				elif phase == 2 and z <= far_z - 0.4:
					Input.action_press(back)
					if not glide:
						Input.action_release(id + "_jump")
					phase = 3
				elif phase == 3 and absf(p.global_position.x) <= absf(edge_x) - 0.1:
					Input.action_release(back)
					Input.action_release(id + "_jump")
					phase = 4
				elif phase == 4 and z <= far_z - 2.0 and p.is_on_floor():
					break
				if p.global_position.y < start.y - 3.0:
					break
				await step(1)
			for a in ["_forward", "_jump", "_left", "_right"]:
				Input.action_release(id + a)
			await step(5)
			if p.is_on_floor() and p.global_position.z <= far_z - 1.0 and p.global_position.y >= start.y - 0.5:
				return true
	return false
