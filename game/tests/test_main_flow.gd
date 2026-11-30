extends "res://tests/support/test_case.gd"
## Split-screen wiring and the title → join → playing → complete flow (with its log lines).

const MAIN := preload("res://scenes/main.tscn")
const LevelData = preload("res://scripts/level/level_data.gd")


func _main() -> Node:
	InputSetup.reset_pads()
	var main := own(MAIN.instantiate())
	await wait_physics_frames(3)
	return main


func _key(keycode: Key, pressed: bool, location := KEY_LOCATION_UNSPECIFIED) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = keycode
	e.keycode = keycode
	e.location = location
	e.pressed = pressed
	Input.parse_input_event(e)


func _press_key(keycode: Key, location := KEY_LOCATION_UNSPECIFIED) -> void:
	_key(keycode, true, location)
	await wait_physics_frames(2)
	_key(keycode, false, location)
	await wait_physics_frames(2)


func _press_pad_a(device: int) -> void:
	var e := InputEventJoypadButton.new()
	e.device = device
	e.button_index = JOY_BUTTON_A
	e.pressed = true
	Input.parse_input_event(e)
	await wait_physics_frames(2)
	e = e.duplicate()
	e.pressed = false
	Input.parse_input_event(e)
	await wait_physics_frames(2)


func test_split_screen_shares_one_world_with_a_camera_per_player() -> void:
	var main := await _main()
	assert_eq(main.views.size(), 2)
	assert_true(main.views[0].world_3d == main.views[1].world_3d, "one shared world")
	assert_true(main.cameras["p1"].target == main.level.players["p1"], "left camera follows Wren")
	assert_true(main.cameras["p2"].target == main.level.players["p2"], "right camera follows Ollie")
	assert_true(main.cameras["p1"].get_viewport() == main.views[0])
	assert_true(main.cameras["p2"].get_viewport() == main.views[1])


func test_state_flow_prints_log_lines() -> void:
	var main := await _main()
	assert_eq(main.state, "title")
	assert_true(main.log_lines.has("MARGINS_READY build=dev"))
	assert_true(main.log_lines.has("MARGINS_STATE title"))
	assert_eq(main.level.process_mode, Node.PROCESS_MODE_DISABLED, "nothing moves on the title screen")

	await _press_key(KEY_SPACE)  # Wren's jump must not skip the title
	assert_eq(main.state, "title")
	await _press_key(KEY_ENTER)
	assert_eq(main.state, "select")
	await _press_key(KEY_ENTER)
	assert_eq(main.state, "join")
	assert_eq(main.chapter_id, "ch1", "Chapter 1 is selected by default")

	await _press_key(KEY_ENTER)
	assert_eq(main.state, "join", "can't start before both players join")
	await _press_key(KEY_SPACE)
	await _press_key(KEY_SHIFT, KEY_LOCATION_RIGHT)
	assert_true(main.joined["p1"] and main.joined["p2"])
	await _press_key(KEY_ENTER)
	assert_eq(main.state, "playing")
	assert_eq(main.level.process_mode, Node.PROCESS_MODE_INHERIT)

	var first_level: Node = main.level
	main.level.game_state.complete()
	await wait_physics_frames(2)
	assert_eq(main.state, "complete")
	assert_true(main.hud.panel_text().contains("complete"))
	await _press_key(KEY_SPACE)
	assert_eq(main.state, "complete", "jumping doesn't dismiss the results")
	await _press_key(KEY_ENTER)
	assert_eq(main.state, "playing")
	assert_true(main.level != first_level, "a fresh run")
	for s in ["select", "join", "playing", "complete"]:
		assert_true(main.log_lines.has("MARGINS_STATE " + s), s)


func test_pads_join_in_press_order_and_rejoin() -> void:
	var main := await _main()
	await _press_key(KEY_ENTER)
	await _press_key(KEY_ENTER)
	await _press_pad_a(4)
	await _press_pad_a(2)
	assert_eq(InputSetup.pad_of["p1"], 4, "first pad to press A is Wren")
	assert_eq(InputSetup.pad_of["p2"], 2)
	await _press_key(KEY_ENTER)
	assert_eq(main.state, "playing")
	InputSetup._on_joy_connection_changed(4, false)
	await wait_physics_frames(2)
	assert_eq(main.level.process_mode, Node.PROCESS_MODE_DISABLED, "paused while Wren's pad is gone")
	assert_true(main.hud.panel_text().contains("rejoin"))
	await _press_pad_a(7)
	assert_eq(InputSetup.pad_of["p1"], 7, "a pad rejoins as Wren")
	assert_eq(main.level.process_mode, Node.PROCESS_MODE_INHERIT, "resumed")
	InputSetup.reset_pads()


func test_same_pad_reconnect_resumes_play() -> void:
	var main := await _main()
	await _press_key(KEY_ENTER)
	await _press_key(KEY_ENTER)
	await _press_pad_a(0)
	await _press_pad_a(1)
	await _press_key(KEY_ENTER)
	assert_eq(main.state, "playing")
	InputSetup._on_joy_connection_changed(1, false)
	await wait_physics_frames(2)
	assert_eq(main.level.process_mode, Node.PROCESS_MODE_DISABLED, "paused")
	InputSetup._on_joy_connection_changed(1, true)
	await wait_physics_frames(2)
	assert_eq(main.level.process_mode, Node.PROCESS_MODE_INHERIT, "the same pad coming back resumes play")
	InputSetup.reset_pads()


func test_keyboard_wren_and_pad_ollie() -> void:
	var main := await _main()
	await _press_key(KEY_ENTER)
	await _press_key(KEY_ENTER)
	await _press_key(KEY_SPACE)
	await _press_pad_a(3)
	assert_eq(InputSetup.pad_of["p2"], 3, "the pad joins as Ollie, not over keyboard Wren")
	await _press_key(KEY_ENTER)
	assert_eq(main.state, "playing")
	await _press_pad_a(6)
	assert_eq(InputSetup.pad_of["p1"], InputSetup.KEYBOARD, "a stray pad mid-game takes no slot")
	assert_eq(main.level.process_mode, Node.PROCESS_MODE_INHERIT)
	InputSetup.reset_pads()


func test_finishing_through_the_goal_zone() -> void:
	# The real path: both players walk into the goal zone (a physics callback), no engine errors.
	var main := await _main()
	await _press_key(KEY_ENTER)
	await _press_key(KEY_ENTER)
	await _press_key(KEY_SPACE)
	await _press_key(KEY_SHIFT, KEY_LOCATION_RIGHT)
	await _press_key(KEY_ENTER)
	var goal_z: float = LevelData.chapter_one()["goal_z"]
	main.level.players["p1"].teleport(Vector3(-0.6, 10.6, goal_z))
	main.level.players["p2"].teleport(Vector3(0.6, 10.6, goal_z))
	await wait_physics_frames(10)
	assert_eq(main.state, "complete")
	assert_eq(main.level.process_mode, Node.PROCESS_MODE_DISABLED)


func test_chapter_select_builds_the_chosen_chapter() -> void:
	var main := await _main()
	await _press_key(KEY_ENTER)
	assert_eq(main.state, "select")
	await _press_key(KEY_DOWN)
	await _press_key(KEY_ENTER)
	assert_eq(main.state, "join")
	assert_eq(main.chapter_id, main.Registry.ENTRIES[main.Registry.ids().find("ch1") + 1]["id"])
	assert_eq(main.level.id, main.chapter_id, "the built level is the chosen one")
	main.level.game_state.complete()
	main._set_state("complete")
	var cancel := InputEventKey.new()
	cancel.physical_keycode = KEY_ESCAPE
	cancel.keycode = KEY_ESCAPE
	cancel.pressed = true
	Input.parse_input_event(cancel)
	await wait_physics_frames(2)
	cancel = cancel.duplicate()
	cancel.pressed = false
	Input.parse_input_event(cancel)
	await wait_physics_frames(2)
	assert_eq(main.state, "select", "Esc on the results goes back to chapter select")
