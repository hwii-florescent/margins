extends Node
## Split-screen game shell. Two SubViewports share one World3D (Wren left, Ollie right).
## Flow: title → select (chapter) → join → playing → complete (START: again · Esc/B: chapters). Every state change prints `MARGINS_STATE <state>`
## (and `MARGINS_READY build=<id>` at start) for the browser smoke test.

const Registry = preload("res://scripts/chapters/registry.gd")
const FollowCamera = preload("res://scripts/render/follow_camera.gd")
const Hud = preload("res://scripts/ui/hud.gd")
const Looks = preload("res://scripts/render/looks.gd")

const PLAYERS := ["p1", "p2"]
const NAMES := {"p1": "Wren", "p2": "Ollie"}
const BUILD_ID_PATH := "res://data/build_id.txt"

var state := ""
var level: Node3D
var hud: CanvasLayer
var views: Array[SubViewport] = []
var cameras := {}
var joined := {"p1": false, "p2": false}
var chapter_id := "ch1"
var select_index := Registry.ids().find("ch1")
var build_id := "dev"
var log_lines: Array[String] = []


func _ready() -> void:
	if FileAccess.file_exists(BUILD_ID_PATH):
		build_id = FileAccess.get_file_as_string(BUILD_ID_PATH).strip_edges()
	_build_views()
	hud = Hud.new()
	add_child(hud)
	InputSetup.pads_changed.connect(_refresh)
	_new_level()
	_log("MARGINS_READY build=" + build_id)
	_set_state("title")
	if OS.get_cmdline_user_args().has("--screenshot-tour"):
		_screenshot_tour.call_deferred()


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
	for id in PLAYERS:
		cameras[id].target = level.players[id]
		cameras[id].snap()
	# Deferred: completion fires from a physics callback (the goal zone), where pausing physics bodies isn't allowed.
	level.game_state.chapter_completed.connect(func(): _set_state("complete"), CONNECT_DEFERRED)
	if chapter_id == "ch1":
		level.players["p2"].tool_used.connect(_on_kazoo)
	hud.bind(level)
	_apply_running()


func _set_state(new_state: String) -> void:
	state = new_state
	_log("MARGINS_STATE " + state)
	_refresh()


func _refresh() -> void:
	_apply_running()
	match state:
		"title":
			hud.show_panel("THE MARGINS\n\nPress START (or Enter)")
		"select":
			var lines := ["Choose a chapter"]
			for i in Registry.ENTRIES.size():
				lines.append(("> %s <" if i == select_index else "%s") % Registry.ENTRIES[i]["title"])
			lines.append("\nUp / Down to choose  ·  START (or Enter) to play")
			hud.show_panel("\n".join(lines))
		"join":
			var lines := ["Join in!"]
			for id in PLAYERS:
				var tool: Node = level.players[id].tool
				var who := "%s (%s)" % [NAMES[id], "hands" if tool == null else tool.display_name.to_lower()]
				var join_key := "Space" if id == "p1" else "Right Shift"
				var status := "READY!" if joined[id] else "press A  ·  keyboard: " + join_key
				lines.append("%s: %s" % [who, status])
			lines.append("\nBoth ready? Press START (or Enter)" if _all_joined() else "")
			hud.show_panel("\n".join(lines))
		"playing":
			var waiting := PLAYERS.filter(func(id): return InputSetup.is_waiting(id))
			if waiting.is_empty():
				hud.show_panel("")
			else:
				hud.show_panel("Controller disconnected\n%s: press A to rejoin" % NAMES[waiting[0]])
		"complete":
			var gs: Node = level.game_state
			var result: String = level.result_text
			if result == "":
				result = "%s complete!\nTime %s · respawns %d" % [level.title, Hud.format_time(gs.elapsed), gs.respawns]
			hud.show_panel(result + "\n\nPress START (or Enter) to play again\nEsc / B: choose a chapter")


func _apply_running() -> void:
	if level == null:
		return
	var waiting := PLAYERS.any(func(id): return InputSetup.is_waiting(id))
	var running := state == "playing" and not waiting
	level.process_mode = Node.PROCESS_MODE_INHERIT if running else Node.PROCESS_MODE_DISABLED


func _all_joined() -> bool:
	return joined["p1"] and joined["p2"]


func _unhandled_input(event: InputEvent) -> void:
	if state in ["join", "playing"]:
		_try_join(event)
	if state == "select":
		var step := int(event.is_action_pressed("ui_down")) - int(event.is_action_pressed("ui_up"))
		if step != 0:
			select_index = posmod(select_index + step, Registry.ENTRIES.size())
			_refresh()
	elif state == "complete" and event.is_action_pressed("ui_cancel"):
		_set_state("select")
	if not event.is_action_pressed("start"):
		return
	match state:
		"title":
			_set_state("select")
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


func _try_join(event: InputEvent) -> void:
	if event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_A:
		# Pads join on the join screen; mid-game only a waiting player can be (re)claimed.
		if state != "join" and not InputSetup.has_waiting():
			return
		var slot := InputSetup.claim(event.device)
		if slot != "":
			joined[slot] = true
			_refresh()
	elif event is InputEventKey and event.pressed and not event.echo and state == "join":
		for id in PLAYERS:
			if event.is_action_pressed(id + "_jump"):
				joined[id] = true
				InputSetup.join_keyboard(id)
				_refresh()


func _process(_delta: float) -> void:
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
