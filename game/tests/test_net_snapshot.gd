extends "res://tests/support/test_case.gd"
## Online pieces that need no network: snapshot encode/apply, input packing, the client mirror in
## main.gd, and the title's Host / Join menu. tools/run-online-test.sh covers two real processes.

const Registry = preload("res://scripts/chapters/registry.gd")
const Snapshot = preload("res://scripts/net/snapshot.gd")
const DrawingState = preload("res://scripts/core/drawing_state.gd")
const MAIN := preload("res://scenes/main.tscn")
const FollowCamera = preload("res://scripts/render/follow_camera.gd")
const Scoreboard = preload("res://scripts/core/scoreboard.gd")
const NetSession = preload("res://scripts/net/net_session.gd")


func _pair(id: String) -> Array:
	var host: Node3D = own(Registry.build(id))
	var client: Node3D = own(Registry.build(id))
	Snapshot.stable_names(host)
	Snapshot.stable_names(client)
	Snapshot.make_mirror(client)
	return [host, client]


func test_snapshot_mirrors_chapter_one_state() -> void:
	var pair := _pair("ch1")
	var host: Node3D = pair[0]
	var client: Node3D = pair[1]
	await wait_physics_frames(2)
	var cat: Node = host.by_name["caterpillar_1"]
	cat.color()
	cat.toot()
	host.flowers[1].grow(0.7)
	host.players["p1"].teleport(Vector3(1.5, 0.1, -3.0))
	host.players["p2"].knock_down()
	host.game_state.reach_checkpoint(2)
	host.result_text = "Wren wins!"
	await wait_physics_frames(30)
	assert_true(cat.motion.progress() > 0.1, "the caterpillar is stretching on the host")
	var snap := Snapshot.encode(host)
	assert_eq(Snapshot.apply(client, snap), 0, "every synced node exists on the client")
	var mirror: Node = client.by_name["caterpillar_1"]
	assert_eq(mirror.state.state, DrawingState.State.AWAKE)
	assert_near(mirror.motion.progress(), cat.motion.progress(), 0.001)
	assert_true(mirror.body.global_position.is_equal_approx(cat.body.global_position), "pose follows the motion %s vs %s (len %s vs %s)" % [mirror.body.global_position, cat.body.global_position, mirror.length(), cat.length()])
	assert_false(mirror.shape.disabled, "colored in: solid on the client too")
	assert_near(client.flowers[1].height, host.flowers[1].height, 0.001)
	assert_true(client.players["p1"].global_position.is_equal_approx(host.players["p1"].global_position))
	assert_true(client.players["p2"].downed, "downed is mirrored")
	assert_eq(client.game_state.checkpoint, 2)
	assert_near(client.game_state.elapsed, host.game_state.elapsed, 0.001)
	assert_eq(client.result_text, "Wren wins!")
	assert_eq(client.players["p1"].get_meta("net_hud"), host.players["p1"].tool.hud_text(), "the crayon count comes from the host")
	assert_eq(client.by_name["bird"].get_meta("marker").cue(), "wren", "markers follow mirrored state")
	assert_eq(mirror.get_meta("marker").cue(), "none")


func test_net_sync_group_uses_net_get_and_net_set() -> void:
	var pair := _pair("ch1")
	for level in pair:
		var lamp := Node3D.new()
		lamp.name = "Lamp"
		lamp.add_to_group("net_sync")
		lamp.set_meta("lit", false)
		level.add_child(lamp)
	var host_lamp: Node3D = pair[0].get_node("Lamp")
	host_lamp.position = Vector3(1, 2, 3)
	host_lamp.visible = false
	var snap := Snapshot.encode(pair[0])
	assert_true(snap["nodes"].has("Lamp"), "group net_sync nodes are carried")
	assert_eq(Snapshot.apply(pair[1], snap), 0)
	var lamp: Node3D = pair[1].get_node("Lamp")
	assert_true(lamp.position.is_equal_approx(Vector3(1, 2, 3)))
	assert_false(lamp.visible)


func test_every_chapter_mirrors_with_no_missing_nodes() -> void:
	for id in Registry.ids():
		var pair := _pair(id)
		await wait_physics_frames(2)
		assert_eq(Snapshot.apply(pair[1], Snapshot.encode(pair[0])), 0, id + " builds the same nodes twice")
		for level in pair:
			level.free()


func test_a_snapshot_for_another_chapter_reports_missing_nodes() -> void:
	var ch1: Node3D = own(Registry.build("ch1"))
	var other: Node3D = own(Registry.build("prologue"))
	assert_true(Snapshot.apply(other, Snapshot.encode(ch1)) > 0)


func test_input_packing_round_trip() -> void:
	Input.action_press("p1_forward", 0.5)
	Input.action_press("p2_jump")
	var packed := Snapshot.pack_input(["p1", "p2"])
	assert_near(packed.get("forward", 0.0), 0.5, 0.01, "strengths survive")
	assert_eq(packed.get("jump", 0.0), 1.0, "both local halves are merged")
	assert_false(packed.has("tool"), "released actions are left out")
	Input.action_release("p1_forward")
	Input.action_release("p2_jump")

	Snapshot.apply_input("p2", {"forward": 0.5, "jump": 1.0, "warp": 1.0, "tool": "yes"})
	assert_near(Input.get_action_strength("p2_forward"), 0.5, 0.01)
	assert_true(Input.is_action_pressed("p2_jump"))
	assert_false(Input.is_action_pressed("p2_tool"), "malformed values are ignored")
	assert_false(Input.is_action_pressed("p1_forward"), "only the named player is driven")
	Snapshot.apply_input("p2", {"forward": 7})
	assert_eq(Input.get_action_strength("p2_forward"), 1.0, "strength is clamped")
	assert_false(Input.is_action_pressed("p2_jump"), "missing means released")
	Snapshot.apply_input("p2", "garbage")
	assert_false(Input.is_action_pressed("p2_forward"))


func test_client_main_mirrors_host_main() -> void:
	InputSetup.reset_pads()
	var host: Node = own(MAIN.instantiate())
	var client: Node = own(MAIN.instantiate())
	await wait_physics_frames(3)
	client.net.mode = "client"  # no socket: snapshots are handed over directly
	host.chapter_id = "ch1"
	host._new_level()
	host.joined = {"p1": true, "p2": true}
	host._set_state("playing")
	client._on_level_requested("ch1", host.level_serial)
	assert_eq(client.level.process_mode, Node.PROCESS_MODE_DISABLED, "the client never simulates")
	await wait_physics_frames(20)
	host.level.by_name["caterpillar_1"].color()
	client._on_snapshot(host._snapshot())
	assert_eq(client.state, "playing")
	assert_eq(client.last_missing, 0)
	assert_eq(client.level.process_mode, Node.PROCESS_MODE_DISABLED, "still not simulating while playing")
	assert_false(client.level.by_name["caterpillar_1"].is_outline())
	var stale: Dictionary = host._snapshot()
	stale["main"]["serial"] = host.level_serial + 5
	stale["main"]["state"] = "select"
	client._on_snapshot(stale)
	assert_eq(client.state, "playing", "snapshots for another level build are dropped")
	host.level.game_state.complete()
	await wait_physics_frames(2)
	client._on_snapshot(host._snapshot())
	assert_eq(client.state, "complete")
	assert_true(client.hud.panel_text().contains("complete"), "results show on the client")
	client.net.mode = ""


func _key(keycode: Key, unicode := 0) -> void:
	for pressed in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = keycode
		e.keycode = keycode
		e.unicode = unicode if pressed else 0
		e.pressed = pressed
		Input.parse_input_event(e)
		await wait_physics_frames(2)


func test_title_offers_host_and_join_with_an_address() -> void:
	InputSetup.reset_pads()
	var main: Node = own(MAIN.instantiate())
	await wait_physics_frames(3)
	assert_true(main.hud.panel_text().contains("Host a LAN game"))
	await _key(KEY_DOWN)
	await _key(KEY_DOWN)
	await _key(KEY_ENTER)
	assert_eq(main.state, "address")
	assert_eq(main.join_address, "127.0.0.1", "defaults to this machine")
	await _key(KEY_RIGHT)
	assert_eq(main.join_address, "127.0.0.2", "a gamepad can change the last number")
	for i in 9:
		await _key(KEY_BACKSPACE)
	for c in "10.0.0.7":
		await _key(KEY_PERIOD if c == "." else KEY_0 + int(c), c.unicode_at(0))
	assert_eq(main.join_address, "10.0.0.7")
	assert_true(main.hud.panel_text().contains("10.0.0.7"))
	await _key(KEY_ESCAPE)
	assert_eq(main.state, "title")
	assert_false(main.net.is_online())


func test_host_waits_for_a_partner_and_can_cancel() -> void:
	InputSetup.reset_pads()
	var main: Node = own(MAIN.instantiate())
	await wait_physics_frames(3)
	await _key(KEY_DOWN)
	await _key(KEY_ENTER)
	if main.state != "host_wait":
		assert_true(main.title_message.contains("Couldn't host"), "a busy port says so on the title")
		return
	assert_true(main.net.is_online())
	assert_true(main.hud.panel_text().contains("Waiting for Ollie"))
	await _key(KEY_ESCAPE)
	assert_eq(main.state, "title")
	assert_false(main.net.is_online(), "cancel closes the port")


class FakePlayer extends Node:
	var camera_yaw := 0.0
	var camera_pitch := 0.0


func test_camera_angles_travel_with_the_input() -> void:
	var client_side := FakePlayer.new()
	client_side.camera_yaw = 1.25
	client_side.camera_pitch = -0.4
	var packed := Snapshot.pack_camera(client_side, {"forward": 1.0})
	assert_near(packed["camera_yaw"], 1.25, 0.001)
	assert_eq(packed["forward"], 1.0, "actions stay in the packet")
	var host_side := FakePlayer.new()
	Snapshot.apply_camera(host_side, packed)
	assert_near(host_side.camera_yaw, 1.25, 0.001, "Ollie on the host looks where the client looks")
	assert_near(host_side.camera_pitch, -0.4, 0.001)
	Snapshot.apply_camera(host_side, {"camera_yaw": NAN, "camera_pitch": 99})
	assert_near(host_side.camera_yaw, 1.25, 0.001, "non-finite angles are ignored")
	assert_near(host_side.camera_pitch, PI / 2.0, 0.001, "pitch is clamped")
	var plain := Node.new()
	assert_eq(Snapshot.pack_camera(plain, {}), {}, "no camera properties: nothing added")
	Snapshot.apply_camera(plain, packed)  # and nothing breaks
	for n in [client_side, host_side, plain]:
		n.free()


func test_the_online_check_script_compiles() -> void:
	var script: Script = load("res://scripts/net/online_check.gd")
	assert_true(script != null and script.can_instantiate(), "tools/run-online-test.sh can start")


func test_host_points_ollies_camera_where_the_client_looks() -> void:
	InputSetup.reset_pads()
	var host: Node = own(MAIN.instantiate())
	await wait_physics_frames(3)
	host.net.mode = "host"  # no socket: the input is queued as if it had arrived
	host.joined = {"p1": true, "p2": true}
	host._set_state("playing")
	host._input_queue.append({"forward": 1.0, "camera_yaw": 0.8})
	await wait_physics_frames(3)
	assert_true(Input.is_action_pressed("p2_forward"), "the client's input drives Ollie")
	var holder: Node = host._camera_holder()
	if "camera_yaw" in holder:
		assert_near(holder.camera_yaw, 0.8, 0.001, "Ollie's view follows the client's camera")
	host._set_state("complete")
	assert_false(Input.is_action_pressed("p2_forward"), "leaving play releases Ollie's input")
	host.net.mode = ""


func _client_main() -> Node:
	InputSetup.reset_pads()
	FollowCamera.capture_mouse(false)
	var client: Node = own(MAIN.instantiate())
	await wait_physics_frames(3)
	client.net.mode = "client"  # no socket
	client._on_level_requested("ch1", 1)
	client._set_state("playing")
	return client


func test_client_look_controls_turn_only_ollies_camera() -> void:
	var client := await _client_main()
	for id in ["p1", "p2"]:
		client.cameras[id].require_capture = false
	Input.action_press("p1_look_left")  # Z, the WASD side's look key
	await wait_physics_frames(20)
	Input.action_release("p1_look_left")
	assert_eq(client.cameras["p1"].camera_yaw, 0.0, "the client never turns its copy of Wren's camera")
	var yaw: float = client.cameras["p2"].camera_yaw
	assert_true(yaw > 0.5, "Z turns Ollie's camera (yaw %.2f)" % yaw)
	var motion := InputEventMouseMotion.new()
	motion.relative = Vector2(100, 0)
	Input.parse_input_event(motion)
	await wait_physics_frames(2)
	assert_eq(client.cameras["p1"].camera_yaw, 0.0, "nor does the mouse")
	assert_near(client.cameras["p2"].camera_yaw, yaw - 100 * FollowCamera.MOUSE_SENSITIVITY, 0.001, "the mouse turns Ollie")
	Input.action_press("p2_look_up")  # P, the arrows side
	await wait_physics_frames(10)
	Input.action_release("p2_look_up")
	assert_true(client.cameras["p2"].camera_pitch < FollowCamera.DEFAULT_PITCH, "P tilts Ollie's camera too")
	var sent := Snapshot.pack_camera(client._camera_holder(), {})
	assert_near(sent["camera_yaw"], client.cameras["p2"].camera_yaw, 0.001, "and those angles are what goes to the host")
	client._on_snapshot({"main": {"serial": client.level_serial, "state": "playing", "cam": {"camera_yaw": 1.0, "camera_pitch": 0.2}},
		"level": {}})
	assert_near(client.cameras["p1"].camera_yaw, 1.0, 0.001, "Wren's view follows the host's Wren")
	client.net.mode = ""
	client._set_state("title")
	assert_eq(client.cameras["p1"].controls, "own", "back on the couch, each camera has its own controls")


func test_host_ignores_local_look_controls_for_ollie() -> void:
	InputSetup.reset_pads()
	var host: Node = own(MAIN.instantiate())
	await wait_physics_frames(3)
	host.net.mode = "host"
	host.joined = {"p1": true, "p2": true}
	host._set_state("playing")
	host._input_queue.append({"camera_yaw": 0.8})
	Input.action_press("p2_look_left")  # [ on the host keyboard (a p2 pad's stick binds the same action)
	await wait_physics_frames(15)
	Input.action_release("p2_look_left")
	assert_near(host.level.players["p2"].camera_yaw, 0.8, 0.001, "only the client's angle steers Ollie")
	assert_eq(host.cameras["p1"].controls, "own", "Wren keeps her own look controls")
	host._set_state("complete")
	host.net.mode = ""


func test_client_leaves_only_on_back_never_on_dash_or_the_mouse_escape() -> void:
	var client := await _client_main()
	client._set_state("complete")
	assert_true(client.hud.panel_text().contains("Esc / pad Back: leave"), "the results say how to leave")
	var b := InputEventJoypadButton.new()
	b.button_index = JOY_BUTTON_B
	b.pressed = true
	Input.parse_input_event(b)
	await wait_physics_frames(2)
	assert_eq(client.net.mode, "client", "B (dash) doesn't end the online game")
	FollowCamera.capture_mouse(true)
	await _key(KEY_ESCAPE)
	assert_eq(client.net.mode, "client", "the Esc that frees the mouse doesn't either")
	assert_false(FollowCamera.mouse_captured)
	await _key(KEY_ESCAPE)
	assert_eq(client.state, "title", "the next Esc leaves")
	assert_false(client.net.is_online())


func test_every_chapter_snapshot_fits_one_fragment() -> void:
	InputSetup.reset_pads()
	var host: Node = own(MAIN.instantiate())
	await wait_physics_frames(3)
	var sizes: Array[String] = []
	for id in Registry.ids():
		host.chapter_id = id
		host._new_level()
		await wait_physics_frames(3)
		var snap: Dictionary = host._snapshot()
		var packet := Snapshot.pack(snap)
		sizes.append("%s %d/%d" % [id, packet.size(), var_to_bytes(snap).size()])
		assert_true(packet.size() <= Snapshot.PACKET_BUDGET, "%s: %d bytes" % [id, packet.size()])
		assert_eq(var_to_str(Snapshot.unpack(packet)), var_to_str(snap), id + " survives the round trip")
	print("snapshot packet / raw bytes: ", ", ".join(sizes))
	assert_eq(Snapshot.unpack(PackedByteArray()), {}, "an empty packet is no snapshot")


func _duel_board(level: Node, method: String) -> Node:
	for node in level.find_children("*", "", true, false):
		if node.has_method(method):
			return node
	return null


func test_online_client_saves_the_duel_result_once() -> void:
	Scoreboard.path = "user://test_scoreboard_net.json"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Scoreboard.path))
	var pair := _pair("duel_tictactoe")
	var board: Node = _duel_board(pair[0], "try_claim")
	Snapshot.apply(pair[1], Snapshot.encode(pair[0]))  # the client watches the duel being played
	board.rules.cells = ["p2", "p2", "p2", "p1", "p1", "", "", "", ""]
	var over := Snapshot.encode(pair[0])
	Snapshot.apply(pair[1], over)
	assert_eq(Scoreboard.wins(), {"p1": 0, "p2": 1}, "the client saved Ollie's win")
	Snapshot.apply(pair[1], over)
	assert_eq(Scoreboard.wins()["p2"], 1, "once, not every snapshot")
	var late: Node3D = own(Registry.build("duel_tictactoe"))
	Snapshot.stable_names(late)
	Snapshot.make_mirror(late)
	Snapshot.apply(late, over)
	assert_eq(Scoreboard.wins()["p2"], 1, "joining after the end saves nothing")
	var race := _pair("duel_hopscotch")
	var course: Node = _duel_board(race[0], "square_under")
	Snapshot.apply(race[1], Snapshot.encode(race[0]))
	course.rules.winner = "p1"
	Snapshot.apply(race[1], Snapshot.encode(race[0]))
	assert_eq(Scoreboard.wins(), {"p1": 1, "p2": 1}, "hopscotch too")
	Scoreboard.path = Scoreboard.DEFAULT_PATH
