extends "res://tests/support/test_case.gd"
## Chapter 6: the shared brush, played with simulated controller input only.

const Sim = preload("res://tests/support/sim.gd")
const Registry = preload("res://scripts/chapters/registry.gd")

var sim
var brush: Node3D


func _start() -> void:
	sim = Sim.new(self)
	sim.level = own(Registry.build("ch6"))
	brush = sim.level.get_node("Brush")
	await sim.step(5)


## The steerer holds `direction` until `done` is true.
func _drive(direction: String, done: Callable, max_frames := 900) -> bool:
	var action: String = brush.steerer + "_" + direction
	Input.action_press(action)
	var ok: bool = await sim.wait_until(done, max_frames)
	Input.action_release(action)
	await sim.step(2)
	return ok


func _drive_to_blocker(shape_name: String) -> bool:
	return await _drive("forward", func(): return brush.blocker == shape_name)


func _paint(shape_name: String) -> bool:
	await sim.tap(brush.painter + "_tool")
	return sim.level.by_name[shape_name].painted


func test_full_chapter_with_inputs_only() -> void:
	await _start()
	assert_eq(brush.steerer, "p1", "Wren steers first")
	assert_true(await _drive_to_blocker("bridge_1"), "a blank bridge stops the brush")
	assert_true(await _paint("bridge_1"), "Ollie paints bridge 1")
	assert_true(await _drive_to_blocker("bridge_2"), "reach bridge 2")
	assert_true(await _paint("bridge_2"), "Ollie paints bridge 2 (off to the right)")
	assert_true(await _drive("right", func(): return brush.global_position.x >= 3.0), "steer onto bridge 2's lane")
	assert_true(await _drive("forward", func(): return brush.swapped_seats), "reach the swap point")
	assert_eq(brush.steerer, "p2", "Ollie steers after the swap")
	assert_eq(sim.level.game_state.checkpoint, 1, "the swap point is a checkpoint")
	assert_true(await _drive_to_blocker("hill"), "reach the blank hill")
	assert_true(await _paint("hill"), "Wren paints the hill")
	assert_true(await _drive_to_blocker("cloud"), "climb the hill to the cloud gap")
	assert_true(brush.global_position.y > 2.9, "the brush rode up the hill")
	assert_true(await _paint("cloud"), "Wren paints the cloud")
	assert_true(await _drive("left", func(): return brush.global_position.x <= -2.0), "steer onto the cloud's lane")
	assert_true(await _drive("forward", func(): return brush.final), "reach the final stroke")
	Input.action_press("p1_tool")
	Input.action_press("p2_tool")
	assert_true(await sim.wait_until(func(): return sim.level.game_state.completed, 150), "the final stroke, both holding")
	assert_true(sim.level.by_name.values().all(func(s): return s.painted), "the world is painted back")
	for id in Sim.BOTH:
		assert_true(sim.player(id).global_position.distance_to(brush.seat(id)) < 0.1, id + " still rides the brush")
	print("    playthrough time: %.1f s" % sim.level.game_state.elapsed)


func test_steering_alone_cannot_pass_a_blank_gap() -> void:
	await _start()
	Input.action_press("p1_forward")
	await sim.tap("p1_tool")  # the steerer's tool doesn't paint
	await sim.step(300)
	Input.action_release("p1_forward")
	await sim.step(2)
	assert_false(sim.level.by_name["bridge_1"].painted, "only the painter can paint")
	assert_true(brush.global_position.z - Brush_half() >= -12.01, "the brush waits at the edge of the blank gap")
	assert_eq(brush.blocker, "", "stopped once released")
	assert_false(sim.level.game_state.completed)


func test_final_stroke_fails_with_one_player_holding() -> void:
	await _start()
	brush.global_position = Vector3(0, 3, -76.0)  # setup: the end of the course (past the swap point)
	await sim.step(2)
	assert_eq(brush.steerer, "p2", "seats swapped on the way")
	assert_true(await _drive("forward", func(): return brush.final, 60), "final stroke begins")
	for id in Sim.BOTH:
		Input.action_press(id + "_tool")
		await sim.step(180)
		Input.action_release(id + "_tool")
		assert_false(sim.level.game_state.completed, id + " alone can't make the final stroke")
		assert_eq(brush.stroke_progress(), 0.0)
	Input.action_press("p1_tool")
	await sim.step(60)
	Input.action_press("p2_tool")
	await sim.step(60)
	assert_false(sim.level.game_state.completed, "1 s together isn't enough")
	Input.action_release("p1_tool")
	await sim.step(2)
	Input.action_press("p1_tool")
	await sim.step(60)
	assert_false(sim.level.game_state.completed, "letting go resets the stroke")
	await sim.step(40)
	assert_true(sim.level.game_state.completed, "1.5 s together paints the last stroke")


func test_net_state_round_trips() -> void:
	await _start()
	var shape: Node3D = sim.level.by_name["hill"]
	shape.net_set({"painted": true})
	assert_true(shape.painted)
	assert_eq(shape.net_get(), {"painted": true})
	brush.net_set({"steerer": "p2", "swapped": true, "final": false, "done": false, "hold": 0.0})
	assert_eq(brush.painter, "p1")
	assert_true(brush.is_in_group("net_sync") and shape.is_in_group("net_sync"))


func Brush_half() -> float:
	return brush.HALF_LENGTH
