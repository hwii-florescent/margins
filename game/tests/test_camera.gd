extends "res://tests/support/test_case.gd"
## Orbit cameras: look input, pitch clamp, camera-relative movement, mouse ownership, spring arm.

const FollowCamera = preload("res://scripts/render/follow_camera.gd")
const Player = preload("res://scripts/game/player.gd")
const LevelBuilder = preload("res://scripts/level/level_builder.gd")


func _world() -> Node3D:
	var root: Node3D = own(Node3D.new())
	root.add_child(LevelBuilder.box_body(Vector3(0, -0.5, 0), Vector3(40, 1, 40)))
	return root


func _player(root: Node3D, id: String, pos: Vector3) -> CharacterBody3D:
	var p: CharacterBody3D = Player.new()
	p.player_id = id
	root.add_child(p)
	p.teleport(pos)
	return p


func _camera(root: Node3D, p: Node3D) -> Camera3D:
	var c: Camera3D = FollowCamera.new()
	c.target = p
	root.add_child(c)
	c.snap()
	return c


func _pair() -> Array:
	var root := _world()
	var p1 := _player(root, "p1", Vector3(-3, 0.1, 0))
	var p2 := _player(root, "p2", Vector3(3, 0.1, 0))
	return [_camera(root, p1), _camera(root, p2), p1, p2]


func test_look_actions_turn_and_tilt_only_own_camera() -> void:
	InputSetup.reset_pads()
	var cams := _pair()
	Input.action_press("p1_look_left")
	await wait_physics_frames(20)
	Input.action_release("p1_look_left")
	assert_true(cams[0].camera_yaw > 0.5, "look_left turns Wren's camera left (yaw %.2f)" % cams[0].camera_yaw)
	assert_eq(cams[1].camera_yaw, 0.0, "Ollie's camera stays")
	assert_near(cams[2].camera_yaw, cams[0].camera_yaw, 0.001, "camera writes yaw to the player")
	Input.action_press("p2_look_up")
	await wait_physics_frames(10)
	Input.action_release("p2_look_up")
	assert_true(cams[1].camera_pitch < FollowCamera.DEFAULT_PITCH, "look_up lowers the arm")
	assert_eq(cams[0].camera_pitch, FollowCamera.DEFAULT_PITCH)


func test_right_stick_of_own_pad_turns_camera() -> void:
	InputSetup.reset_pads()
	InputSetup.claim(2)
	InputSetup.claim(5)
	var axes := InputMap.action_get_events("p1_look_right").filter(func(e): return e is InputEventJoypadMotion)
	assert_eq(axes.size(), 1)
	assert_eq(axes[0].axis, JOY_AXIS_RIGHT_X)
	assert_eq(axes[0].device, 2)
	var cams := _pair()
	var stick := InputEventJoypadMotion.new()
	stick.device = 5
	stick.axis = JOY_AXIS_RIGHT_X
	stick.axis_value = 1.0
	Input.parse_input_event(stick)
	await wait_physics_frames(20)
	stick.axis_value = 0.0
	Input.parse_input_event(stick)
	await wait_physics_frames(2)
	assert_true(cams[1].camera_yaw < -0.5, "Ollie's stick right turns his camera right (yaw %.2f)" % cams[1].camera_yaw)
	assert_eq(cams[0].camera_yaw, 0.0, "Wren's camera stays")
	InputSetup.reset_pads()


func test_pitch_is_clamped() -> void:
	var cams := _pair()
	Input.action_press("p1_look_down")
	await wait_physics_frames(120)
	Input.action_release("p1_look_down")
	assert_near(cams[0].camera_pitch, FollowCamera.MAX_PITCH, 0.0001, "top clamp")
	Input.action_press("p1_look_up")
	await wait_physics_frames(150)
	Input.action_release("p1_look_up")
	assert_near(cams[0].camera_pitch, FollowCamera.MIN_PITCH, 0.0001, "bottom clamp")


func test_forward_follows_camera_yaw() -> void:
	var cams := _pair()
	await wait_physics_frames(10)
	var p: CharacterBody3D = cams[2]
	var start := p.global_position
	cams[0].camera_yaw = PI / 2.0
	Input.action_press("p1_forward")
	await wait_physics_frames(30)
	Input.action_release("p1_forward")
	var moved := p.global_position - start
	assert_true(moved.x < -1.5, "forward at yaw 90° goes along −X (moved %s)" % moved)
	assert_near(moved.z, 0.0, 0.05, "no drift along Z")
	assert_true(p.facing.x < -0.99, "facing follows the move")


func test_mouse_turns_only_wren_on_keyboard() -> void:
	InputSetup.reset_pads()
	var cams := _pair()
	for c in cams.slice(0, 2):
		c.require_capture = false
	var motion := InputEventMouseMotion.new()
	motion.relative = Vector2(100, 50)
	Input.parse_input_event(motion)
	await wait_physics_frames(2)
	assert_near(cams[0].camera_yaw, -100 * FollowCamera.MOUSE_SENSITIVITY, 0.001, "mouse right turns Wren right")
	assert_near(cams[0].camera_pitch, FollowCamera.DEFAULT_PITCH + 50 * FollowCamera.MOUSE_SENSITIVITY, 0.001)
	assert_eq(cams[1].camera_yaw, 0.0, "Ollie never uses the mouse")
	InputSetup.claim(3)  # Wren on a pad: the mouse is not hers
	var yaw: float = cams[0].camera_yaw
	Input.parse_input_event(motion)
	await wait_physics_frames(2)
	assert_eq(cams[0].camera_yaw, yaw, "a pad Wren ignores the mouse")
	InputSetup.reset_pads()


func test_spring_arm_shortens_next_to_wall() -> void:
	var root := _world()
	var p := _player(root, "p1", Vector3(0, 0.1, 0))
	var open := _camera(root, p)
	assert_near(open.arm_length, FollowCamera.DISTANCE, 0.001, "nothing behind: full arm")
	root.add_child(LevelBuilder.box_body(Vector3(0, 2, 2.0), Vector3(12, 6, 0.5)))
	await wait_physics_frames(3)
	assert_true(open.arm_length < 2.0, "wall 2 m behind pulls the arm in (%.2f)" % open.arm_length)
	assert_true(open.global_position.z < 1.75 - FollowCamera.ARM_RADIUS + 0.05, "camera stays in front of the wall")


func test_snap_resets_view_behind_the_player() -> void:
	var cams := _pair()
	cams[0].turn(1.0, 0.5)
	cams[0].snap()
	assert_eq(cams[0].camera_yaw, 0.0)
	assert_eq(cams[0].camera_pitch, FollowCamera.DEFAULT_PITCH)
	var to_player: Vector3 = cams[2].global_position - cams[0].global_position
	assert_true(to_player.z < -5.0, "camera sits behind (+Z of) the player")


func test_no_keyboard_key_is_shared() -> void:
	var keys := []
	for player in InputSetup.PLAYERS:
		for action in InputSetup.ACTIONS:
			for e in InputMap.action_get_events("%s_%s" % [player, action]):
				if e is InputEventKey:
					keys.append(["%s_%s" % [player, action], e])
	for e in InputMap.action_get_events("start"):
		keys.append(["start", e])
	for i in keys.size():
		for j in range(i + 1, keys.size()):
			assert_false(keys[i][1].is_match(keys[j][1]), "%s and %s share a key" % [keys[i][0], keys[j][0]])
