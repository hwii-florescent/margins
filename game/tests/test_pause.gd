extends "res://tests/support/test_case.gd"
## The pause menu: START or Esc / pad Back pauses play for both players, the level stops, and the
## menu resumes, restarts from the checkpoint or quits. Online, the client's commands go to the host
## (here handed over directly; tools/run-online-test.sh drives two real processes).

const MAIN := preload("res://scenes/main.tscn")
const FollowCamera = preload("res://scripts/render/follow_camera.gd")


func _key(keycode: Key) -> void:
	for pressed in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = keycode
		e.keycode = keycode
		e.pressed = pressed
		Input.parse_input_event(e)
		await wait_physics_frames(2)


func _pad(button: JoyButton, device := 0) -> void:
	for pressed in [true, false]:
		var e := InputEventJoypadButton.new()
		e.device = device
		e.button_index = button
		e.pressed = pressed
		Input.parse_input_event(e)
		await wait_physics_frames(2)


## Pushes the left stick down (or up) past the deadzone in several motion events, as a real stick
## does, holds it, and lets go.
func _stick(value: float, device := 0, hold := 10) -> void:
	for v in [value * 0.6, value * 0.8, value, 0.0]:
		var e := InputEventJoypadMotion.new()
		e.device = device
		e.axis = JOY_AXIS_LEFT_Y
		e.axis_value = v
		Input.parse_input_event(e)
		await wait_physics_frames(hold)


func _playing() -> Node:
	InputSetup.reset_pads()
	FollowCamera.capture_mouse(false)
	var main: Node = own(MAIN.instantiate())
	await wait_physics_frames(3)
	main.joined = {"p1": true, "p2": true}
	main._set_state("playing")
	await wait_physics_frames(2)
	return main


func test_start_pauses_and_the_level_freezes() -> void:
	var main := await _playing()
	var p1: Node = main.level.players["p1"]
	await _pad(JOY_BUTTON_START, 3)
	assert_eq(main.state, "paused", "any pad's START pauses")
	assert_eq(main.level.process_mode, Node.PROCESS_MODE_DISABLED, "the simulation stops")
	assert_true(main.hud.panel_text().contains("> Resume <"), main.hud.panel_text())
	assert_true(main.hud.panel_text().contains("Restart from checkpoint"))
	assert_true(main.hud.panel_text().contains("Quit to chapter select"))
	assert_true(main.log_lines.has("MARGINS_STATE paused"))
	var elapsed: float = main.level.game_state.elapsed
	var at: Vector3 = p1.global_position
	Input.action_press("p1_forward")
	await wait_physics_frames(20)
	Input.action_release("p1_forward")
	assert_eq(main.level.game_state.elapsed, elapsed, "the clock doesn't run while paused")
	assert_true(p1.global_position.is_equal_approx(at), "and Wren doesn't walk")
	await _pad(JOY_BUTTON_START, 5)
	assert_eq(main.state, "playing", "START resumes")
	assert_eq(main.level.process_mode, Node.PROCESS_MODE_INHERIT)
	await wait_physics_frames(5)
	assert_true(main.level.game_state.elapsed > elapsed, "the clock runs again")


func test_escape_and_pad_back_pause_and_resume() -> void:
	var main := await _playing()
	await _key(KEY_ESCAPE)
	assert_eq(main.state, "paused", "Esc pauses")
	await _key(KEY_ESCAPE)
	assert_eq(main.state, "playing", "Esc resumes")
	await _pad(JOY_BUTTON_BACK)
	assert_eq(main.state, "paused", "pad Back pauses")
	await _pad(JOY_BUTTON_BACK)
	assert_eq(main.state, "playing", "pad Back resumes")
	await _key(KEY_ENTER)
	assert_eq(main.state, "paused", "Enter (START on the keyboard) pauses")
	await _pad(JOY_BUTTON_B)
	assert_eq(main.state, "paused", "B (dash) doesn't resume")


func test_the_escape_that_frees_the_mouse_does_not_pause() -> void:
	var main := await _playing()
	FollowCamera.capture_mouse(true)
	await _key(KEY_ESCAPE)
	assert_false(FollowCamera.mouse_captured)
	assert_eq(main.state, "playing", "that Esc only frees the mouse")
	await _key(KEY_ESCAPE)
	assert_eq(main.state, "paused")
	FollowCamera.capture_mouse(true)
	await _key(KEY_ESCAPE)
	assert_eq(main.state, "paused", "a captured mouse is freed first while paused too")
	await _key(KEY_ESCAPE)
	assert_eq(main.state, "playing")


func test_pausing_frees_the_mouse_and_stills_the_cameras() -> void:
	var main := await _playing()
	FollowCamera.capture_mouse(true)
	await _pad(JOY_BUTTON_START)
	assert_eq(main.state, "paused")
	assert_false(FollowCamera.mouse_captured, "so the next Esc resumes")
	assert_eq(main.cameras["p1"].controls, "none", "paused cameras don't turn")
	await _key(KEY_ESCAPE)
	assert_eq(main.state, "playing", "one Esc resumes")
	assert_eq(main.cameras["p1"].controls, "own")


func test_arrows_dpad_and_stick_move_the_highlight() -> void:
	var main := await _playing()
	await _key(KEY_ESCAPE)
	await _key(KEY_DOWN)
	assert_eq(main.pause_index, 1, "arrow down")
	assert_true(main.hud.panel_text().contains("> Restart from checkpoint <"))
	await _pad(JOY_BUTTON_DPAD_DOWN, 2)
	assert_eq(main.pause_index, 2, "d-pad down")
	await _stick(1.0, 1)
	assert_eq(main.pause_index, 0, "a held stick moves once, and the menu wraps")
	await _stick(-1.0, 1)
	assert_eq(main.pause_index, 2, "stick up")
	await _key(KEY_UP)
	assert_eq(main.pause_index, 1, "arrow up")
	await _key(KEY_ESCAPE)
	await _key(KEY_ESCAPE)
	assert_eq(main.pause_index, 0, "the highlight starts on Resume each time")


func test_resume_option_with_a_and_with_enter() -> void:
	var main := await _playing()
	await _key(KEY_ESCAPE)
	assert_eq(main.state, "paused")
	await _pad(JOY_BUTTON_A, 1)
	assert_eq(main.state, "playing", "A picks Resume")
	await _key(KEY_ESCAPE)
	assert_eq(main.state, "paused")
	await _key(KEY_ENTER)
	assert_eq(main.state, "playing", "Enter picks Resume")
	assert_eq(main.level.process_mode, Node.PROCESS_MODE_INHERIT)


func test_restart_from_checkpoint_respawns_both_and_revives() -> void:
	var main := await _playing()
	var gs: Node = main.level.game_state
	gs.reach_checkpoint(2)
	var p1: Node = main.level.players["p1"]
	var p2: Node = main.level.players["p2"]
	p1.teleport(gs.checkpoints[2]["p1"] + Vector3(0, 0.1, -6))
	p2.teleport(gs.checkpoints[2]["p2"] + Vector3(0, 0.1, -3))
	await wait_physics_frames(2)
	p2.knock_down()
	assert_true(p2.downed)
	var respawns: int = gs.respawns
	await _pad(JOY_BUTTON_START)
	await _pad(JOY_BUTTON_DPAD_DOWN)
	await _pad(JOY_BUTTON_A)
	assert_eq(main.state, "playing", "restarting resumes play")
	for p in [p1, p2]:
		var spawn: Vector3 = gs.checkpoints[2][p.player_id]
		assert_near(p.global_position.distance_to(spawn), 0.0, 0.3, p.player_id + " is back at the checkpoint")
	assert_false(p2.downed, "and revived")
	assert_eq(gs.respawns, respawns + 2, "counted like a both-downed respawn")
	assert_eq(gs.checkpoint, 2, "the checkpoint is kept")
	var r: Dictionary = main.level.get_node("PlaytestLog").rooms[-1]
	assert_eq([r.restarts, r.p1.falls, r.p2.falls], [1, 0, 0], "logged as a restart, not falls")


func test_restart_mid_chase_resets_the_blank() -> void:
	var main := await _playing()
	main.chapter_id = "ch5"
	main._new_level()
	main.level.game_state.reach_checkpoint(2)  # the Blank room: its checkpoint is ahead of the wall
	await wait_physics_frames(2)
	await _pad(JOY_BUTTON_START)
	var blank: Node = main.level.find_child("Blank", true, false)
	blank.start()  # the chase is on and has taken a line (staged while paused)
	blank.front_z = blank.start_z - 0.5
	blank.lines[0].erase()
	await _pad(JOY_BUTTON_DPAD_DOWN)
	await _pad(JOY_BUTTON_A)
	assert_eq(main.state, "playing")
	var spawn_z: float = main.level.game_state.checkpoints[2]["p1"].z
	assert_true(spawn_z < blank.start_z - 1.0, "respawning there doesn't meet the wall (%.1f vs %.1f)" % [spawn_z, blank.start_z])
	assert_true(not blank.running or blank.front_z > blank.start_z - 0.2, "the wall goes back")
	assert_false(blank.lines[0].is_erased(), "and its lines come back")


func test_quit_returns_to_chapter_select() -> void:
	var main := await _playing()
	await _key(KEY_ESCAPE)
	await _key(KEY_UP)
	assert_eq(main.pause_index, 2)
	await _key(KEY_ENTER)
	assert_eq(main.state, "select", "Quit goes to chapter select")
	assert_eq(main.level.process_mode, Node.PROCESS_MODE_DISABLED)
	var log: Node = main.level.get_node("PlaytestLog")
	assert_eq(log.ended, "quit", "the playtest log is finished on Quit")
	assert_true(FileAccess.file_exists(log.path), "and written")
	await _key(KEY_ENTER)
	assert_eq(main.state, "join", "and the menus work from there")


func test_no_pause_outside_play() -> void:
	InputSetup.reset_pads()
	var main: Node = own(MAIN.instantiate())
	await wait_physics_frames(3)
	await _pad(JOY_BUTTON_START)
	assert_eq(main.state, "select", "START on the title still starts")
	await _key(KEY_ESCAPE)
	assert_eq(main.state, "select", "Esc on a couch chapter select does nothing")


# --- online, with no socket: the host hears the client's commands, the client mirrors the host

func _host() -> Node:
	var host := await _playing()
	host.net.mode = "host"
	return host


func test_host_obeys_the_clients_pause_commands() -> void:
	var host := await _host()
	host.net.pause_requested.emit("pause")
	assert_eq(host.state, "paused", "the client can pause the host's game")
	assert_eq(host.level.process_mode, Node.PROCESS_MODE_DISABLED)
	host.net.pause_requested.emit("down")
	assert_eq(host.pause_index, 1)
	host.net.pause_requested.emit("quit")
	assert_eq(host.state, "paused", "a client can't send the host to chapter select")
	host.net.pause_requested.emit("bogus")
	assert_eq(host.state, "paused")
	var gs: Node = host.level.game_state
	var respawns: int = gs.respawns
	host.net.pause_requested.emit("restart")
	assert_eq(host.state, "playing", "the client's restart")
	assert_eq(gs.respawns, respawns + 2)
	host.net.pause_requested.emit("resume")
	assert_eq(host.state, "playing", "resume outside the menu does nothing")
	host.net.pause_requested.emit("pause")
	host.net.pause_requested.emit("resume")
	assert_eq(host.state, "playing", "the client's resume")
	host.net.mode = ""


func test_host_quit_sends_both_to_chapter_select() -> void:
	var host := await _host()
	await _key(KEY_ESCAPE)
	await _key(KEY_UP)
	await _key(KEY_ENTER)
	assert_eq(host.state, "select")
	assert_eq(host._snapshot()["main"]["state"], "select", "the client follows the host's snapshot")
	host.net.mode = ""


func _client() -> Node:
	InputSetup.reset_pads()
	FollowCamera.capture_mouse(false)
	var client: Node = own(MAIN.instantiate())
	await wait_physics_frames(3)
	client.net.mode = "client"  # no socket
	client._on_level_requested("ch1", 1)
	client._set_state("playing")
	return client


func _host_snapshot(client: Node, state: String, pause_index := 0) -> void:
	client._on_snapshot({"main": {"serial": client.level_serial, "state": state, "pause": pause_index}, "level": {}})


func test_client_shows_the_hosts_pause_menu() -> void:
	var client := await _client()
	_host_snapshot(client, "paused")
	assert_eq(client.state, "paused", "both machines show the panel")
	assert_true(client.hud.panel_text().contains("> Resume <"))
	assert_true(client.hud.panel_text().contains("Leave the online game"), "the client's quit leaves")
	_host_snapshot(client, "paused", 1)
	assert_true(client.hud.panel_text().contains("> Restart from checkpoint <"), "the host's highlight")
	_host_snapshot(client, "paused", 99)
	assert_eq(client.pause_index, 2, "a bad index is clamped")
	_host_snapshot(client, "playing")
	assert_eq(client.state, "playing")
	assert_eq(client.level.process_mode, Node.PROCESS_MODE_DISABLED, "the client never simulates")
	client.net.mode = ""


class FakeNet extends "res://scripts/net/net_session.gd":
	var sent: Array[String] = []

	func send_pause(command: String) -> void:
		sent.append(command)


func test_client_sends_every_pause_command_to_the_host() -> void:
	var client := await _client()
	client.net.mode = ""
	var fake := FakeNet.new()
	fake.mode = "client"
	client.add_child(fake)
	client.net = fake
	await _key(KEY_ESCAPE)
	assert_eq(client.state, "playing", "the client only asks; the host's snapshot pauses it")
	assert_eq(fake.sent, ["pause"] as Array[String], "Esc asks the host to pause")
	assert_true(fake.is_online(), "and doesn't leave the online game")
	await _pad(JOY_BUTTON_START)
	_host_snapshot(client, "paused")
	await _key(KEY_DOWN)
	await _pad(JOY_BUTTON_A)  # the host hasn't moved the highlight yet: Resume
	_host_snapshot(client, "paused", 1)
	await _key(KEY_ENTER)
	await _pad(JOY_BUTTON_BACK)
	await _pad(JOY_BUTTON_START)
	await _key(KEY_ESCAPE)
	assert_eq(fake.sent, ["pause", "pause", "down", "resume", "restart", "resume", "resume", "resume"] as Array[String])
	assert_true(fake.is_online(), "none of them leaves")
	fake.mode = ""


func test_client_quit_leaves_the_online_game() -> void:
	var client := await _client()
	_host_snapshot(client, "paused", 2)
	await _pad(JOY_BUTTON_A)
	assert_false(client.net.is_online(), "Quit on the client leaves")
	assert_eq(client.state, "title")
