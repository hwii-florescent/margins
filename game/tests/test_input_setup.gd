extends "res://tests/support/test_case.gd"

const PLAYERS := ["p1", "p2"]
const ACTIONS := ["left", "right", "forward", "back", "jump", "tool", "dash", "grab", "ping"]


func _events(action: String) -> Array:
	return InputMap.action_get_events(action)


func test_all_player_actions_exist() -> void:
	for player in PLAYERS:
		for action in ACTIONS:
			assert_true(InputMap.has_action("%s_%s" % [player, action]), "%s_%s" % [player, action])
	assert_true(InputMap.has_action("start"))


func test_start_shares_no_event_with_player_actions() -> void:
	for start_event in _events("start"):
		for player in PLAYERS:
			for action in ACTIONS:
				for e in _events("%s_%s" % [player, action]):
					assert_false(e.is_match(start_event), "start collides with %s_%s" % [player, action])


func test_keyboard_keys_differ_between_players() -> void:
	for action in ACTIONS:
		for e1 in _events("p1_" + action):
			if not e1 is InputEventKey:
				continue
			for e2 in _events("p2_" + action):
				if e2 is InputEventKey:
					assert_false(e1.is_match(e2), "keyboard " + action)


func test_claiming_a_pad_binds_it_to_the_first_free_player() -> void:
	InputSetup.reset_pads()
	assert_eq(InputSetup.claim(3), "p1")
	assert_eq(InputSetup.claim(5), "p2")
	assert_eq(InputSetup.claim(7), "", "both slots taken")
	assert_eq(InputSetup.claim(3), "", "a pad can't claim twice")
	var jump_pads := []
	for e in _events("p1_jump"):
		if e is InputEventJoypadButton:
			jump_pads.append(e.device)
	assert_eq(jump_pads, [3])
	InputSetup.reset_pads()


func test_disconnected_pad_waits_and_rejoins() -> void:
	InputSetup.reset_pads()
	InputSetup.claim(3)
	InputSetup.claim(5)
	InputSetup._on_joy_connection_changed(3, false)
	assert_true(InputSetup.is_waiting("p1"))
	assert_false(InputSetup.is_waiting("p2"))
	assert_eq(InputSetup.claim(9), "p1", "a new pad takes the waiting slot")
	assert_false(InputSetup.is_waiting("p1"))
	InputSetup.reset_pads()


func test_same_pad_reconnecting_resumes() -> void:
	# Godot and browsers usually give a reconnected pad its old id.
	InputSetup.reset_pads()
	InputSetup.claim(0)
	InputSetup.claim(1)
	InputSetup._on_joy_connection_changed(1, false)
	assert_true(InputSetup.is_waiting("p2"))
	InputSetup._on_joy_connection_changed(1, true)
	assert_false(InputSetup.is_waiting("p2"), "same id back: play resumes")
	InputSetup._on_joy_connection_changed(1, false)
	assert_eq(InputSetup.claim(1), "p2", "or its A press reclaims the waiting slot")
	assert_false(InputSetup.is_waiting("p2"))
	InputSetup.reset_pads()


func test_keyboard_join_keeps_the_slot() -> void:
	InputSetup.reset_pads()
	InputSetup.join_keyboard("p1")
	assert_eq(InputSetup.claim(4), "p2", "a pad can't take Wren's keyboard slot")
	assert_eq(InputSetup.claim(5), "")
	InputSetup.reset_pads()


func test_no_two_keyboard_bindings_match() -> void:
	var keys := []
	for player in PLAYERS:
		for action in ACTIONS:
			for e in _events("%s_%s" % [player, action]):
				if e is InputEventKey:
					keys.append(["%s_%s" % [player, action], e])
	for i in keys.size():
		for j in range(i + 1, keys.size()):
			assert_false(keys[i][1].is_match(keys[j][1]), "%s and %s share a key" % [keys[i][0], keys[j][0]])


func _pad_buttons(action: String) -> Array:
	var buttons := []
	for e in _events(action):
		if e is InputEventJoypadButton:
			buttons.append(e.button_index)
	return buttons


func test_pad_layout_b_dash_x_grab_rb_ping_rt_tool() -> void:
	InputSetup.reset_pads()
	InputSetup.claim(2)
	assert_eq(_pad_buttons("p1_dash"), [JOY_BUTTON_B])
	assert_eq(_pad_buttons("p1_grab"), [JOY_BUTTON_X])
	assert_eq(_pad_buttons("p1_ping"), [JOY_BUTTON_RIGHT_SHOULDER])
	assert_eq(_pad_buttons("p1_tool"), [], "RB no longer uses the tool")
	var triggers := _events("p1_tool").filter(func(e): return e is InputEventJoypadMotion and e.axis == JOY_AXIS_TRIGGER_RIGHT)
	assert_eq(triggers.size(), 1, "RT uses the tool")
	InputSetup.reset_pads()
