extends Node
## Split-screen game shell. Two SubViewports share one World3D (Wren left, Ollie right).
## Flow: title → select (chapter) → join → playing ⇄ paused → complete (START: again · Esc / pad Back: chapters).
## In play, START or Esc / pad Back pauses (the level stops); the pause menu resumes, restarts from the checkpoint
## or quits to chapter select. Every state change prints `MARGINS_STATE <state>`
## (and `MARGINS_READY build=<id>` at start) for the browser smoke test.
## Online (LAN, scripts/net): the title also offers Host / Join. The host plays Wren and simulates;
## the client plays Ollie, sends its input every tick and mirrors the host's snapshots and state.
## Back / leave is Esc or the pad's Back button, never pad B (that is dash) and never the Esc press
## that frees a captured mouse, so no gameplay press can end an online game or skip the results.

const Registry = preload("res://scripts/chapters/registry.gd")
const FollowCamera = preload("res://scripts/render/follow_camera.gd")
const Hud = preload("res://scripts/ui/hud.gd")
const Looks = preload("res://scripts/render/looks.gd")
const NetSession = preload("res://scripts/net/net_session.gd")
const Snapshot = preload("res://scripts/net/snapshot.gd")
const Sfx = preload("res://scripts/audio/sfx.gd")

const PLAYERS := ["p1", "p2"]
const NAMES := {"p1": "Wren", "p2": "Ollie"}
const BUILD_ID_PATH := "res://data/build_id.txt"
const BACK := "Esc / pad Back"  ## how the panels name the back / leave button (see _is_back)

var state := ""
var level: Node3D
var hud: CanvasLayer
var sfx: Node
var views: Array[SubViewport] = []
var cameras := {}
var joined := {"p1": false, "p2": false}
var chapter_id := "ch1"
var select_index := Registry.ids().find("ch1")
var build_id := "dev"
var log_lines: Array[String] = []

const TITLE_OPTIONS := ["Play on this couch", "Host a LAN game", "Join a LAN game"]
var title_index := 0
const PAUSE_OPTIONS := ["Resume", "Restart from checkpoint", "Quit to chapter select"]
const PAUSE_PICKS := ["resume", "restart", "quit"]  ## the _pause_command each option runs
const REMOTE_PAUSE := ["pause", "resume", "up", "down", "restart"]  ## what the host accepts from its client
var pause_index := 0
var title_message := ""     ## e.g. why an online game ended; shown on the title
var join_address := "127.0.0.1"
var net: Node               ## NetSession
var level_serial := 0       ## bumps on every level build, so the client drops stale snapshots
var applied_serial := -1    ## client: serial of the last snapshot applied
var last_missing := 0       ## client: synced nodes the last snapshot named that this level lacks
var snapshot_bytes := 0     ## host: size of the last snapshot packet sent (compressed)
var _input_queue: Array = []  ## host: client input states, applied one per tick so no tap is lost
var _remote_input := {}
var _sent_input = null


func _ready() -> void:
	if FileAccess.file_exists(BUILD_ID_PATH):
		build_id = FileAccess.get_file_as_string(BUILD_ID_PATH).strip_edges()
	_build_views()
	net = NetSession.new()
	net.name = "Net"
	add_child(net)
	net.connected.connect(_on_net_connected)
	net.disconnected.connect(_leave_online)
	net.level_requested.connect(_on_level_requested)
	net.snapshot_received.connect(func(packet): _on_snapshot(Snapshot.unpack(packet)))
	net.input_received.connect(func(input): _input_queue.append(input))
	net.join_requested.connect(_on_remote_join)
	net.event_received.connect(_on_net_event)
	net.pause_requested.connect(func(cmd): if cmd in REMOTE_PAUSE: _pause_command(cmd))
	hud = Hud.new()
	add_child(hud)
	sfx = Sfx.new()
	add_child(sfx)
	sfx.forwarded.connect(net.send_event)  # host: the client hears our sounds
	net.event_received.connect(sfx.play_event)  # client: plays the host's sounds
	InputSetup.pads_changed.connect(_refresh)
	_new_level()
	_log("MARGINS_READY build=" + build_id)
	_set_state("title")
	if OS.get_cmdline_user_args().has("--screenshot-tour"):
		_screenshot_tour.call_deferred()
	if OS.get_cmdline_user_args().has("--net-check"):
		var check: Node = load("res://scripts/net/online_check.gd").new()
		check.name = "NetCheck"
		add_child(check)


func _build_views() -> void:
	var world := World3D.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#9ED8F2")  # Sky Crayon softened toward paper (as in the Blender concept)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Palette.color("paper")
	env.ambient_light_energy = 0.55
	world.environment = env
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.add_theme_constant_override("separation", 6)
	add_child(row)
	for id in PLAYERS:
		var container := SubViewportContainer.new()
		container.stretch = true
		container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		container.size_flags_vertical = Control.SIZE_EXPAND_FILL
		row.add_child(container)
		var view := SubViewport.new()
		view.world_3d = world
		container.add_child(view)
		views.append(view)
		var camera: Camera3D = FollowCamera.new()
		camera.current = true
		view.add_child(camera)
		cameras[id] = camera
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, -30, 0)
	sun.light_energy = 1.1
	sun.shadow_enabled = true
	views[0].add_child(sun)


func _new_level() -> void:
	if level != null:
		level.free()
	level = Registry.build(chapter_id)
	views[0].add_child(level)
	Snapshot.stable_names(level)
	level_serial += 1
	if net.mode == "client":
		Snapshot.make_mirror(level)
	net.send_level(chapter_id, level_serial)
	for id in PLAYERS:
		cameras[id].target = level.players[id]
		cameras[id].snap()
	# Deferred: completion fires from a physics callback (the goal zone), where pausing physics bodies isn't allowed.
	level.game_state.chapter_completed.connect(func(): if net.mode != "client": _set_state("complete"), CONNECT_DEFERRED)
	if chapter_id == "ch1":
		level.players["p2"].tool_used.connect(_on_kazoo)
	hud.bind(level)
	sfx.bind(level)
	if net.mode != "client": preload("res://scripts/core/playtest_log.gd").attach(level)  # the host or offline only
	_apply_running()


func _set_state(new_state: String) -> void:
	if net.mode == "host" and new_state != "playing":
		_input_queue.clear()
		_remote_input = {}
		Snapshot.apply_input("p2", {})
	state = new_state
	if state == "paused":
		FollowCamera.capture_mouse(false)  # so the next Esc resumes instead of only freeing the mouse
	# Online, each machine's look controls turn only its own player's camera; the other one's angles
	# come over the network (the client's Ollie angles in its input, the host's Wren in snapshots).
	# Paused, no camera turns.
	for id in PLAYERS:
		cameras[id].controls = "none" if _is_remote(id) or state == "paused" else ("all" if net.mode == "client" else "own")
	_log("MARGINS_STATE " + state)
	_refresh()


func _refresh() -> void:
	_apply_running()
	match state:
		"title":
			var lines := ["THE MARGINS"]
			if title_message != "":
				lines.append(title_message)
			if _online_available():
				lines.append("")
				for i in TITLE_OPTIONS.size():
					lines.append(("> %s <" if i == title_index else "%s") % TITLE_OPTIONS[i])
				lines.append("\nUp / Down to choose  ·  START (or Enter)")
			else:
				lines.append("\nPress START (or Enter)")
			hud.show_panel("\n".join(lines))
		"host_wait":
			var ips := Array(IP.get_local_addresses()).filter(func(a): return a.count(".") == 3 and not a.begins_with("127."))
			hud.show_panel("Hosting a LAN game (you are Wren)\nYour address: %s  ·  port %d\n\nWaiting for Ollie to join…\n%s: cancel"
				% [", ".join(ips) if not ips.is_empty() else "127.0.0.1", NetSession.PORT, BACK])
		"address":
			hud.show_panel("Join a LAN game (you are Ollie)\nHost address:\n[ %s ]\n\nType it (digits and dots, Backspace)\nor Left / Right to change the last number\nSTART (or Enter): connect  ·  %s: back" % [join_address, BACK])
		"connecting":
			hud.show_panel("Connecting to %s…\n%s: cancel" % [join_address, BACK])
		"select" when net.mode == "client":
			hud.show_panel("Connected! The host is choosing a chapter:\n%s\n\n%s: leave" % [Registry.ENTRIES[select_index]["title"], BACK])
		"select":
			var lines := ["Choose a chapter"]
			for i in Registry.ENTRIES.size():
				lines.append(("> %s <" if i == select_index else "%s") % Registry.ENTRIES[i]["title"])
			lines.append("\nUp / Down to choose  ·  START (or Enter) to play" + ("  ·  %s: leave" % BACK if net.is_online() else ""))
			hud.show_panel("\n".join(lines))
		"join":
			var lines := ["Join in!"]
			for id in PLAYERS:
				var tool: Node = level.players[id].tool
				var who := "%s (%s)" % [NAMES[id], "hands" if tool == null else tool.display_name.to_lower()]
				var join_key := "Space" if id == "p1" else "Right Shift"
				if net.is_online():
					join_key = "Space"
				var status := "READY!" if joined[id] else "press A  ·  keyboard: " + join_key
				if not joined[id] and net.is_online() and _is_remote(id):
					status = "waiting for them to press A / Space"
				lines.append("%s: %s" % [who, status])
			if net.mode == "client":
				lines.append("\nThe host starts when both are ready" if _all_joined() else "")
				lines.append("%s: leave the online game" % BACK)
			else:
				lines.append("\nBoth ready? Press START (or Enter)" if _all_joined() else "")
			hud.show_panel("\n".join(lines))
		"playing":
			var waiting := PLAYERS.filter(func(id): return InputSetup.is_waiting(id))
			if waiting.is_empty():
				hud.show_panel("")
			else:
				hud.show_panel("Controller disconnected\n%s: press A to rejoin" % NAMES[waiting[0]])
		"paused":
			var lines := ["Paused"]
			for i in PAUSE_OPTIONS.size():
				var option: String = PAUSE_OPTIONS[i]
				if PAUSE_PICKS[i] == "quit" and net.mode == "client":
					option = "Leave the online game"
				lines.append(("> %s <" if i == pause_index else "%s") % option)
			lines.append("\nUp / Down to choose  ·  A (or Enter) to pick\nSTART or %s: resume" % BACK)
			hud.show_panel("\n".join(lines))
		"complete":
			var gs: Node = level.game_state
			var result: String = level.result_text
			if result == "":
				result = "%s complete!\nTime %s · respawns %d" % [level.title, Hud.format_time(gs.elapsed), gs.respawns]
			if net.mode == "client":
				hud.show_panel(result + "\n\nThe host picks what's next\n%s: leave the online game" % BACK)
			else:
				hud.show_panel(result + "\n\nPress START (or Enter) to play again\n%s: choose a chapter" % BACK)


func _apply_running() -> void:
	if level == null:
		return
	var waiting := PLAYERS.any(func(id): return InputSetup.is_waiting(id) and not _is_remote(id))
	# The client never simulates: it only mirrors the host's snapshots.
	var running: bool = state == "playing" and not waiting and net.mode != "client"
	level.process_mode = Node.PROCESS_MODE_INHERIT if running else Node.PROCESS_MODE_DISABLED


func _all_joined() -> bool:
	return joined["p1"] and joined["p2"]


## The Esc press that frees a captured mouse does only that: it never reaches the menus below.
func _input(event: InputEvent) -> void:
	if FollowCamera.mouse_captured and event is InputEventKey and event.pressed and event.physical_keycode == KEY_ESCAPE:
		FollowCamera.capture_mouse(false)
		get_viewport().set_input_as_handled()


## Back / leave: Esc or the pad's Back (Select / View) button. Not ui_cancel, whose pad B is also dash.
static func _is_back(event: InputEvent) -> bool:
	if event is InputEventKey:
		return event.pressed and not event.echo and event.physical_keycode == KEY_ESCAPE
	return event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_BACK


func _unhandled_input(event: InputEvent) -> void:
	if state in ["playing", "paused"] and _pause_input(event):
		return
	if net.mode == "client":
		_client_input(event)
		return
	if state in ["join", "playing"]:
		_try_join(event)
	if state == "title" and _online_available():
		var step := int(event.is_action_pressed("ui_down")) - int(event.is_action_pressed("ui_up"))
		if step != 0:
			title_index = posmod(title_index + step, TITLE_OPTIONS.size())
			_refresh()
	elif state == "address":
		if _is_back(event):
			_set_state("title")
		elif event.is_action_pressed("start"):
			_connect()
		else:
			_edit_address(event)
		return
	elif state in ["host_wait", "connecting"]:
		if _is_back(event):
			_leave_online("")
		return
	if state == "select" and net.is_online() and _is_back(event):
		_leave_online("")
		return
	if state == "select":
		var step := int(event.is_action_pressed("ui_down")) - int(event.is_action_pressed("ui_up"))
		if step != 0:
			select_index = posmod(select_index + step, Registry.ENTRIES.size())
			_refresh()
	elif state == "complete" and _is_back(event):
		_set_state("select")
	if not event.is_action_pressed("start"):
		return
	match state:
		"title":
			match title_index if _online_available() else 0:
				0:
					_set_state("select")
				1:
					_start_host()
				2:
					_set_state("address")
		"select":
			chapter_id = Registry.ENTRIES[select_index]["id"]
			_new_level()
			_set_state("join")
		"join":
			if _all_joined():
				_set_state("playing")
		"complete":
			_new_level()
			_set_state("playing")


## In play, START (any pad, or Enter) or Esc / pad Back pauses. Paused, a pad's START or Esc / pad Back
## resumes and A or Enter picks the highlighted option (Up / Down move it, see _process).
## Returns true when the press was the pause menu's.
func _pause_input(event: InputEvent) -> bool:
	if state == "playing":
		if event.is_action_pressed("start") or _is_back(event):
			_pause_command("pause")
			return true
		return false
	if _is_back(event) or (event is InputEventJoypadButton and event.is_action_pressed("start")):
		_pause_command("resume")
		return true
	var enter: bool = event is InputEventKey and event.pressed and not event.echo \
		and event.physical_keycode in [KEY_ENTER, KEY_KP_ENTER]
	var pad_a: bool = event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_A
	if enter or pad_a:
		_pause_command(PAUSE_PICKS[pause_index])
		return true
	return false


## One pause-menu command: pause, resume, up, down, restart or quit. The simulation is the host's, so the
## client sends its commands there, except quit, which on the client leaves the online game.
func _pause_command(cmd: String) -> void:
	if net.mode == "client":
		if cmd == "quit":
			_leave_online("")
		else:
			net.send_pause(cmd)
		return
	match cmd:
		"pause" when state == "playing":
			pause_index = 0
			_set_state("paused")
		"up", "down" when state == "paused":
			pause_index = posmod(pause_index + (1 if cmd == "down" else -1), PAUSE_OPTIONS.size())
			_refresh()
		"resume" when state == "paused":
			_set_state("playing")
		"restart" when state == "paused":
			_restart_from_checkpoint()
			_set_state("playing")
		"quit" when state == "paused":
			if level.has_node("PlaytestLog"):
				level.get_node("PlaytestLog").finish("quit")
			_set_state("select")


## Both players start again at the current checkpoint, as when both are downed. A room that resets
## itself (Chapter 5's Blank chase) goes back too.
func _restart_from_checkpoint() -> void:
	get_tree().call_group("room_restart", "restart_room")
	for id in PLAYERS:
		var player: Node = level.players[id]
		player.throw(0.0)
		level.game_state.respawn(player)
		player.revive()
	if level.has_node("PlaytestLog"):
		level.get_node("PlaytestLog").note_restart()


func _try_join(event: InputEvent) -> void:
	if event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_A:
		# Pads join on the join screen; mid-game only a waiting player can be (re)claimed.
		if state != "join" and not InputSetup.has_waiting():
			return
		var slot := InputSetup.claim(event.device)
		if slot != "" and not _is_remote(slot):
			joined[slot] = true
			_refresh()
	elif event is InputEventKey and event.pressed and not event.echo and state == "join":
		for id in PLAYERS:
			if event.is_action_pressed(id + "_jump") and not _is_remote(id):
				joined[id] = true
				InputSetup.join_keyboard(id)
				_refresh()


## The client's menus belong to the host: here it can only join (as Ollie) or leave.
func _client_input(event: InputEvent) -> void:
	if _is_back(event) and state in ["connecting", "select", "join", "complete"]:
		_leave_online("")
		return
	if state != "join" or joined["p2"]:
		return
	var pad: bool = event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_A
	var key: bool = event is InputEventKey and event.pressed and not event.echo \
		and (event.is_action_pressed("p1_jump") or event.is_action_pressed("p2_jump"))
	if pad:
		# Keep the pad on the local Ollie slot, so its look stick turns Ollie's camera. Movement reads
		# both slots, so WASD and the arrows both move Ollie too.
		InputSetup.join_keyboard("p1")
		InputSetup.claim(event.device)
	elif key:
		InputSetup.join_keyboard("p1")
	if pad or key:
		net.send_join()


func _edit_address(event: InputEvent) -> void:
	var step := int(event.is_action_pressed("ui_right")) - int(event.is_action_pressed("ui_left"))
	if step != 0:
		var parts := join_address.split(".")
		if parts.size() == 4 and parts[3].is_valid_int():
			parts[3] = str(posmod(int(parts[3]) + step, 256))
			join_address = ".".join(parts)
	elif event is InputEventKey and event.pressed:
		if event.keycode == KEY_BACKSPACE:
			join_address = join_address.left(-1)
		elif event.unicode > 0 and "0123456789.".contains(char(event.unicode)) and join_address.length() < 15:
			join_address += char(event.unicode)
	_refresh()


func _online_available() -> bool:
	return not OS.has_feature("web")  # no ENet in browsers


## A player whose controls are on the other machine.
func _is_remote(id: String) -> bool:
	return (net.mode == "host" and id == "p2") or (net.mode == "client" and id == "p1")


func _start_host() -> void:
	var err: Error = net.host()
	if err != OK:
		title_message = "Couldn't host on port %d (%s)" % [NetSession.PORT, error_string(err)]
		_refresh()
		return
	title_message = ""
	_log("MARGINS_NET hosting port %d" % NetSession.PORT)
	_set_state("host_wait")


func _connect() -> void:
	var err: Error = net.join(join_address)
	if err != OK:
		title_message = "Couldn't connect to %s (%s)" % [join_address, error_string(err)]
		_set_state("title")
		return
	title_message = ""
	_set_state("connecting")


func _on_net_connected() -> void:
	_log("MARGINS_NET connected as " + net.mode)
	joined = {"p1": false, "p2": false}
	hud.net_label = "online · you are " + ("Wren" if net.mode == "host" else "Ollie")
	if net.mode == "host":
		net.send_level(chapter_id, level_serial)
		_set_state("select")
	# The client waits in "connecting" until the host's level and first snapshot arrive.


## Back to local play on the title; `reason` says why when the other side left.
func _leave_online(reason: String) -> void:
	net.close()
	_input_queue.clear()
	_remote_input = {}
	_sent_input = null
	Snapshot.apply_input("p2", {})
	joined = {"p1": false, "p2": false}
	hud.net_label = ""
	title_message = reason
	if reason != "":
		_log("MARGINS_NET " + reason)
	_new_level()  # a fresh copy that simulates locally again
	_set_state("title")


func _on_remote_join() -> void:
	if state == "join":
		joined["p2"] = true
		_refresh()


func _on_net_event(event: String) -> void:
	if event == "kazoo":
		_on_kazoo(level.players["p2"])


func _on_level_requested(id: String, serial: int) -> void:
	if not Registry.ids().has(id):
		push_warning("host asked for unknown chapter " + id)
		return
	chapter_id = id
	_new_level()
	level_serial = serial


func _on_snapshot(snap: Dictionary) -> void:
	var main_state = snap.get("main")
	var level_state = snap.get("level")
	if not (main_state is Dictionary and level_state is Dictionary):
		return
	if int(main_state.get("serial", -1)) != level_serial:
		return  # for a level we haven't built yet (or an old one)
	last_missing = Snapshot.apply(level, level_state)
	applied_serial = level_serial
	Snapshot.apply_camera(cameras["p1"], main_state.get("cam"))  # the left view looks where the host's Wren looks
	var menu_before := [select_index, joined.duplicate(), pause_index]
	select_index = clampi(int(main_state.get("select", 0)), 0, Registry.ENTRIES.size() - 1)
	pause_index = clampi(int(main_state.get("pause", 0)), 0, PAUSE_OPTIONS.size() - 1)
	var j = main_state.get("joined")
	if j is Array and j.size() == 2:
		joined = {"p1": j[0] == true, "p2": j[1] == true}
	var host_state := str(main_state.get("state", ""))
	if host_state in ["select", "join", "playing", "paused", "complete"] and host_state != state:
		_set_state(host_state)
	elif menu_before != [select_index, joined, pause_index]:
		_refresh()


## Where Ollie's view angles live: his orbit camera (it writes them to the player every frame),
## or the player itself when the camera has none.
func _camera_holder() -> Node:
	return cameras["p2"] if "camera_yaw" in cameras["p2"] else level.players["p2"]


func _snapshot() -> Dictionary:
	return {
		"main": {"serial": level_serial, "state": state, "select": select_index, "pause": pause_index, "joined": [joined["p1"], joined["p2"]],
			"cam": Snapshot.pack_camera(cameras["p1"], {})},
		"level": Snapshot.encode(level),
	}


func _physics_process(_delta: float) -> void:
	match net.mode:
		"host":
			if state == "playing":
				if not _input_queue.is_empty():
					_remote_input = _input_queue.pop_front()
				# ponytail: one queued input state per tick keeps short taps; a backlog past 8 (a lag
				# spike) is skipped, which can drop a tap. Timestamped input would fix that.
				while _input_queue.size() > 8:
					_remote_input = _input_queue.pop_front()
				Snapshot.apply_input("p2", _remote_input)  # overrides any local device on p2
				Snapshot.apply_camera(_camera_holder(), _remote_input)
			if net.has_partner():
				# ponytail: full state every tick, deflated to one ENet fragment (under 1200 bytes; per-chapter
				# sizes in reports/onlinefix.md). A chapter that outgrows it needs changed-nodes-only packets.
				var packet := Snapshot.pack(_snapshot())
				snapshot_bytes = packet.size()
				net.send_snapshot(packet)
		"client":
			var input := Snapshot.pack_camera(_camera_holder(), Snapshot.pack_input(["p1", "p2"])) if state == "playing" else {}
			if input != _sent_input:
				net.send_input(input)
				_sent_input = input


func _process(_delta: float) -> void:
	if state == "paused":
		# Polled, not read from events, so a held stick moves the highlight once per push.
		var step := int(Input.is_action_just_pressed("ui_down")) - int(Input.is_action_just_pressed("ui_up"))
		if step != 0:
			_pause_command("down" if step > 0 else "up")
	if state != "playing" or level == null:
		return
	for drawing in level.drawings:
		if drawing.has_meta("marker"):
			drawing.get_meta("marker").set_highlight(false)
	for id in PLAYERS:
		var player: Node = level.players[id]
		if player.tool == null or not player.tool.has_method("current_target"):
			continue
		var target: Node = player.tool.current_target(player)
		if target != null and target.has_meta("marker"):
			target.get_meta("marker").set_highlight(true)
	hud.refresh()


func _on_kazoo(target: Node) -> void:
	if target == null:
		return
	net.send_event("kazoo")
	var note := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 0.16
	ball.height = 0.24
	note.mesh = ball
	note.material_override = Looks.flat("ollie")
	views[0].add_child(note)
	note.global_position = level.players["p2"].eye_position() + Vector3(0.3, 0.3, 0)
	var tween := note.create_tween()
	tween.tween_property(note, "position", note.position + Vector3(0.4, 1.4, 0), 0.9)
	tween.tween_callback(note.queue_free)


func _log(line: String) -> void:
	print(line)
	log_lines.append(line)


## `godot --path game -- --screenshot-tour <dir>`: stages key moments and saves PNGs, then quits.
## Waits on physics ticks and game conditions (not render frames), so a slow software renderer
## can't change what is staged.
func _screenshot_tour() -> void:
	var args := OS.get_cmdline_user_args()
	var flag := args.find("--screenshot-tour")
	var out_dir: String = args[flag + 1] if args.size() > flag + 1 else "user://"
	await _shot(out_dir, "01-title")
	joined = {"p1": true, "p2": true}
	_set_state("join")
	await _shot(out_dir, "02-join")
	_set_state("playing")
	var p1: Node = level.players["p1"]
	var p2: Node = level.players["p2"]
	var cat: Node = level.by_name["caterpillar_1"]
	p1.teleport(cat.tail + Vector3(-0.6, 0.1, 1.0))
	p2.teleport(cat.tail + Vector3(0.6, 0.1, 2.4))
	await _ticks(30)
	await _shot(out_dir, "03-room1-cue")

	p1.tool.rules.color(cat)
	cat.toot()
	await _until(func(): return cat.motion.progress() >= 1.0)
	cat.toot()  # frozen at full length
	p1.teleport(cat.tail + Vector3(-0.6, 0.75, -4.7))  # on the bridge, over the lava
	p2.teleport(cat.tail + Vector3(0.6, 0.1, 0.3))
	await _ticks(30)
	await _shot(out_dir, "04-room1-bridge")

	var bird: Node = level.by_name["bird"]
	p1.tool.rules.color(bird)
	p1.teleport(bird.low + Vector3(-0.6, 0.4, 0))
	p2.teleport(bird.low + Vector3(0.6, 0.4, 0))
	await _ticks(10)
	bird.toot()
	await _until(func(): return bird.motion.progress() >= 0.6)
	await _shot(out_dir, "05-room2-bird")

	var cloud: Node = level.by_name["cloud"]
	p1.tool.rules.color(cloud)
	cloud.toot()
	p1.teleport(Vector3(-0.6, 6.1, cloud.position.z + 6.5))
	p2.teleport(Vector3(0.6, 6.1, cloud.position.z + 7.5))
	await _until(func(): return level.flowers[2].height >= 1.8)
	await _shot(out_dir, "06-room4-rain")
	level.game_state.complete()
	await _shot(out_dir, "07-complete")
	get_tree().quit()


func _ticks(count: int) -> void:
	for i in count:
		await get_tree().physics_frame


func _until(condition: Callable, max_ticks := 1200) -> void:
	for i in max_ticks:
		if condition.call():
			return
		await get_tree().physics_frame


func _shot(out_dir: String, shot_name: String) -> void:
	# Freeze the world while the (slow) renderer catches up, so nothing moves between staging and capture.
	var was := level.process_mode
	level.process_mode = Node.PROCESS_MODE_DISABLED
	for i in 8:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var path := out_dir.path_join(shot_name + ".png")
	var image := get_viewport().get_texture().get_image()
	image.resize(1280, 720, Image.INTERPOLATE_LANCZOS)  # keep committed screenshots small
	image.save_png(path)
	print("saved " + path)
	level.process_mode = was
