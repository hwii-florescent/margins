extends RefCounted
## Drives a built level with simulated controller input only (Input.action_press/release),
## stepping fixed physics frames. Room routines play each room the way two players would.

const LevelBuilder = preload("res://scripts/level/level_builder.gd")
const LevelData = preload("res://scripts/level/level_data.gd")
const DrawingState = preload("res://scripts/core/drawing_state.gd")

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


## Color → wake → freeze at full length → both cross. Returns true when both reached `land_z`.
func bridge(caterpillar_name: String, approach_z: float, land_z: float) -> bool:
	var cat := drawing(caterpillar_name)
	if not await walk_to_z(BOTH, approach_z):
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


func room1() -> bool:
	return await bridge("caterpillar_1", -6.5, -19.0)


func room2() -> bool:
	var bird := drawing("bird")
	if not await walk_to_z(BOTH, -26.0):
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
	return await walk_to_z(BOTH, -32.5)


func room3() -> bool:
	if not await bridge("caterpillar_2", -34.5, -45.6):
		return false
	if not await bridge("caterpillar_3", -45.7, -56.6):
		return false
	return await bridge("caterpillar_4", -56.7, -68.0)


func room4() -> bool:
	var cloud := drawing("cloud")
	if not await walk_to_z(BOTH, -71.0):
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
	return await walk_to_z(BOTH, -84.5, true)
