extends "res://tests/support/sim.gd"
## Chapter 2 rooms played with simulated input only (on top of the generic Sim helpers).

const Ch2 = preload("res://scripts/chapters/ch2/build.gd")
const Registry = preload("res://scripts/chapters/registry.gd")

var data := Ch2.layout()


func build_ch2() -> Node3D:
	level = test.own(Registry.build("ch2"))
	return level


func part(name: String) -> Node:
	return level.by_name[name]


func tape() -> Node:
	return player("p1").tool


## Turns a player to face `direction` with a one-frame tap (barely moves them).
func face(id: String, direction: String) -> void:
	Input.action_press(id + "_" + direction)
	await step(1)
	Input.action_release(id + "_" + direction)
	await step(1)


## Walks forward and hops onto a platform body (a trolley, a bubble) ahead, stopping over its middle.
## `ride` is what standing_on reports for it.
func hop_onto(ids: Array, body: Node3D, ride: Node, max_frames := 400) -> bool:
	var done := {}
	var jump_held := {}
	for i in max_frames:
		for id in ids:
			if done.has(id):
				continue
			var p: CharacterBody3D = player(id)
			var ahead: float = p.global_position.z - (body.aim_point() if body.has_method("aim_point") else body.global_position).z
			if ahead > 0.15:
				Input.action_press(id + "_forward")
			else:
				Input.action_release(id + "_forward")
			if jump_held.get(id, false):
				Input.action_release(id + "_jump")
				jump_held[id] = false
			elif p.is_on_floor() and p.standing_on != ride and ahead > 0.3 and ahead < 2.4:
				Input.action_press(id + "_jump")
				jump_held[id] = true
			if p.standing_on == ride and absf(ahead) < 0.6 and absf(p.velocity.z) < 0.3:
				done[id] = true
				Input.action_release(id + "_forward")
				Input.action_release(id + "_jump")
		if done.size() == ids.size():
			return true
		if OS.has_environment("CH2_DEBUG") and i % 10 == 0:
			var p0: CharacterBody3D = player(ids[0])
			print("    hop f", i, " p=", p0.global_position, " v=", p0.velocity, " floor=", p0.is_on_floor(), " body=", body.global_position)
		await step(1)
	for id in ids:
		Input.action_release(id + "_forward")
		Input.action_release(id + "_jump")
	return false


func x(id: String) -> float:
	return player(id).global_position.x


func start_checkpoint(index: int) -> void:
	level.game_state.checkpoint = index
	for id in BOTH:
		player(id).teleport(level.game_state.checkpoints[index][id])
	await step(10)


func room1() -> bool:
	var flap: Node = part("FlapBridge")
	if not await walk_to_z(BOTH, -7.3):
		return _fail("step 1")
	await tap("p2_tool")
	if flap.state != "open" or not await wait_until(flap.is_settled, 120):
		return _fail("step 2")
	await tap("p1_tool")
	if tape().pending != part("FlapAnchor"):
		return _fail("step 3")
	await tap("p1_tool")
	if flap.state != "strapped" or not await wait_until(flap.is_settled, 120):
		return _fail("step 4")
	return await walk_to_z(BOTH, -19.0)


func room2() -> bool:
	var lift: Node = part("Lift")
	var crate: Node = part("Crate")
	# Wren steps onto the lift; Ollie goes to the rope, far from it, and snips it.
	if not await walk_to_z(["p1"], -38.0):
		return _fail("step 5")
	if not await walk_until(["p1"], "left", func(id): return player(id).standing_on == lift, true):
		return _fail("step 6")
	if not await walk_to_z(["p2"], -24.0):
		return _fail("step 7")
	await tap("p2_tool")
	if not lift.rising or not await wait_until(lift.is_up, 300):
		return _fail("step 8")
	if not await wait_until(func(): return crate.state == "landed", 120):
		return _fail("step 9")
	# Up top, Wren tapes from Ollie's crate (first) to the tower anchor (second): the trolley reels him up.
	if not await walk_to_z(["p1"], -41.0):
		return _fail("step 10")
	if not await walk_until(["p1"], "right", func(id): return x(id) >= 2.0):
		return _fail("step 11")
	await face("p1", "back")
	await tap("p1_tool")
	await face("p1", "forward")
	await tap("p1_tool")
	var strip: Node = part("CrateAnchor").strip
	if strip == null or strip.kind != "zipline" or strip.b != part("TowerAnchor"):
		return _fail("step 12")
	if not await walk_until(["p1"], "left", func(id): return x(id) <= -0.6):
		return _fail("step 13")
	if not await walk_until(["p2"], "right", func(id): return x(id) >= 2.7):
		return _fail("step 14")
	if not await hop_onto(["p2"], strip.trolley, strip):
		return _fail("step 15")
	if not await wait_until(func(): return strip.phase == "arrived", 600):
		return _fail("step 16")
	if not await walk_to_z(["p2"], -43.0):
		return _fail("ollie off the trolley")
	return await walk_until(["p2"], "left", func(id): return x(id) <= 0.6)


## One relay leg: Ollie cuts the door at door_z, Wren tapes the zipline, both ride it down and walk to land_z.
func relay_leg(door: int, zip: int, land_z: float) -> bool:
	var door_flap: Node = part("Door%d" % door)
	var door_z: float = data["doors"][door - 1]["z"]
	if not await walk_to_z(BOTH, door_z + 1.5):
		return _fail("step 17")
	await tap("p2_tool")
	if door_flap.state != "open" or not await wait_until(door_flap.is_settled, 120):
		return _fail("step 18")
	var start: Node = part("Zip%dStart" % zip)
	if not await walk_to_z(BOTH, start.global_position.z + 1.6):
		return _fail("step 19")
	await tap("p1_tool")
	await tap("p1_tool")
	var strip: Node = start.strip
	if strip == null or strip.kind != "zipline":
		return _fail("step 20")
	if not await hop_onto(BOTH, strip.trolley, strip):
		return _fail("step 21")
	if not await wait_until(func(): return strip.phase == "arrived", 600):
		return _fail("step 22")
	return await walk_to_z(BOTH, land_z)


func room3() -> bool:
	if not await relay_leg(1, 1, -71.0 + 3.0):
		return _fail("step 23")
	return await relay_leg(2, 2, -92.0)


func room4() -> bool:
	if not await walk_to_z(BOTH, -94.0):
		return _fail("step 24")
	await tap("p1_tool")
	await tap("p1_tool")
	var strip: Node = part("BridgeStart").strip
	if strip == null or strip.kind != "bridge":
		return _fail("step 25")
	if not await walk_to_z(BOTH, -107.0):
		return _fail("step 26")
	var ramp: Node = part("Ramp")
	await tap("p2_tool")
	if ramp.state != "open" or not await wait_until(ramp.is_settled, 120):
		return _fail("step 27")
	return await walk_to_z(BOTH, -118.0, true)


func _fail(tag: String) -> bool:
	print("    ch2 sim stopped at ", tag, "  p1=", player("p1").global_position, " p2=", player("p2").global_position)
	return false
