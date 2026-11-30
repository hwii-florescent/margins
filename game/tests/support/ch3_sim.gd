extends "res://tests/support/ch2_sim.gd"
## Chapter 3 rooms played with simulated input only (reuses the Chapter 2 sim's face / hop_onto helpers).

const Ch3 = preload("res://scripts/chapters/ch3/build.gd")


func build_ch3() -> Node3D:
	level = test.own(Registry.build("ch3"))
	return level


## Ollie alone over the gutter: he shouts a bubble at the edge, rides it up to each age, then tries every
## dash / jump timing of solo_can_cross from its far rim (the bubble only rises, so the rim stays put).
## He starts his run at age 5.4 and leaves the rim about 0.2 s later: the latest that beats the pop at 6 s, so the
## highest take-off (a younger bubble is lower, so a weaker one).
## Returns the farthest z he reached while still above floor height: where a far floor would have caught him.
## A fresh bubble for each try.
func ollie_gutter_reach() -> float:
	var gutter: Dictionary = Ch3.layout()["gutter"]
	var p := player("p2")
	var reach := {"z": INF}
	var track := func():
		if p.global_position.y > 0.0:
			reach["z"] = minf(reach["z"], p.global_position.z)
	for age in [5.4]:
		for dash_at in [null, 0.5, 0.3, 0.1]:
			for jump_delay in [-1, 5, 6]:
				if dash_at == null and jump_delay != 6:
					continue
				for b in speech().bubbles:
					b.pop()
				p.teleport(Vector3(0, 0.1, gutter["near"] + 0.1))   # right at the edge: the bubble as far out as it goes
				await step(20)
				await face("p2", "forward")
				var bubble: Node3D = speech().use(p)
				if bubble == null or not await hop_onto(["p2"], bubble, bubble):
					print("    gutter check: Ollie never got onto his bubble")
					return -INF   # can't check, so don't pass
				await wait_until(func(): return bubble.age >= age - 0.5, 400)
				test.get_tree().physics_frame.connect(track)
				await _solo_try("p2", p.global_position, bubble.centre.z - bubble.RADIUS, gutter["far"], 0.0, dash_at, jump_delay)
				test.get_tree().physics_frame.disconnect(track)
	print("    Ollie's farthest reach off his own bubble: z %.2f (gutter far edge %.2f)" % [reach["z"], gutter["far"]])
	return reach["z"]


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
