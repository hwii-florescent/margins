extends "res://tests/support/ch2_sim.gd"
## Chapter 3 rooms played with simulated input only (reuses the Chapter 2 sim's face / hop_onto helpers).

const Ch3 = preload("res://scripts/chapters/ch3/build.gd")


func build_ch3() -> Node3D:
	level = test.own(Registry.build("ch3"))
	return level


func gloves() -> Node:
	return player("p1").tool


func speech() -> Node:
	return player("p2").tool


## Holds Wren's tool for at least `frames`, then until `ready` is true, then lets go (the punch).
func charge_and_punch(frames: int, ready := func(): return true, max_frames := 600) -> void:
	Input.action_press("p1_tool")
	await step(frames)
	await wait_until(ready, max_frames)
	Input.action_release("p1_tool")
	await step(2)


func ferry() -> bool:
	if not await walk_to_z(BOTH, -7.3):
		return _fail("ferry walk")
	await tap("p2_tool")
	var bubble: Node3D = speech().bubbles[0]
	if not bubble.active:
		return _fail("no bubble")
	if not await hop_onto(["p2"], bubble, bubble):
		return _fail("ollie boards")
	await charge_and_punch(62)
	if bubble.drift.length() < 10.0:
		return _fail("bubble not launched")
	if not await wait_until(func(): return bubble.drift.length() < 1.0 or not bubble.active, 300):
		return _fail("bubble flight")
	if not await walk_to_z(["p2"], -28.0):
		return _fail("ollie to plate")
	if not level.by_name["GutterBridge"].solid:
		return _fail("bridge")
	return await walk_to_z(["p1"], -28.0)


func stairs() -> bool:
	var bell: Node = level.by_name["Bell"]
	if not await walk_until(["p1"], "left", func(id): return x(id) <= -3.0):
		return _fail("wren left")
	if not await walk_to_z(["p2"], -31.6):
		return _fail("ollie forward")
	if not await walk_until(["p2"], "left", func(id): return x(id) <= -1.4):
		return _fail("ollie left")
	await face("p2", "left")
	var a: Node3D = speech().use(player("p2"))
	await step(50)
	if not await walk_until(["p2"], "back", func(id): return z(id) >= -30.0):
		return _fail("ollie back")
	await face("p2", "left")
	var b: Node3D = speech().use(player("p2"))
	if a == null or b == null:
		return _fail("bubbles")
	if not await hop_onto(["p1"], b, b):
		return _fail("wren onto low bubble")
	if not await hop_onto(["p1"], a, a):
		return _fail("wren onto high bubble")
	await charge_and_punch(20, func(): return player("p1").global_position.y >= 1.75)
	if not bell.rung or level.by_name["Gate"].solid:
		return _fail("bell")
	return await walk_to_z(BOTH, -40.0)


## Wren waits beside the cannon's lane; Ollie puts a bubble in it; the caught ball gets POWed home.
func return_to_sender() -> bool:
	var cannon: Node = level.by_name["Cannon"]
	if not await walk_until(["p2"], "right", func(id): return x(id) >= -0.9):
		return _fail("ollie right")
	if not await walk_to_z(["p2"], -45.6):
		return _fail("ollie forward")
	if not await walk_until(["p1"], "right", func(id): return x(id) >= -1.5):
		return _fail("wren out of the lane")
	if not await walk_to_z(["p1"], -43.8):
		return _fail("wren forward")
	await face("p2", "left")
	var bubble: Node3D = speech().use(player("p2"))
	if bubble == null:
		return _fail("bubble")
	if not await wait_until(func(): return cannon.ball_state == "caught", 400):
		return _fail("catch")
	await charge_and_punch(62)
	if not await wait_until(func(): return cannon.is_sunk, 200):
		return _fail("sink")
	return await walk_to_z(BOTH, -61.0)
