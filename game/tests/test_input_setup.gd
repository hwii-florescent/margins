extends "res://tests/support/test_case.gd"


func _events(action: String) -> Array:
	return InputMap.action_get_events(action)


func test_all_player_actions_exist() -> void:
	for player in ["p1", "p2"]:
		for action in ["left", "right", "forward", "back", "jump", "tool"]:
			assert_true(InputMap.has_action("%s_%s" % [player, action]), "%s_%s" % [player, action])
	assert_true(InputMap.has_action("start"))


func test_start_shares_no_event_with_player_actions() -> void:
	for start_event in _events("start"):
		for player in ["p1", "p2"]:
			for action in ["left", "right", "forward", "back", "jump", "tool"]:
				for e in _events("%s_%s" % [player, action]):
					assert_false(e.is_match(start_event), "start collides with %s_%s" % [player, action])


func test_keyboard_keys_differ_between_players() -> void:
	for action in ["left", "right", "forward", "back", "jump", "tool"]:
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
