extends Node
## Two-process LAN check, started by tools/run-online-test.sh as
## `godot --headless --path game -- --net-check host|client` (main.gd adds this node as "NetCheck").
## The host plays Wren and the client plays Ollie, each with its own machine's controls (pressed
## through Input.action_press, exactly like a player's keys). First every registry chapter is loaded
## on the client and must mirror with no missing nodes; then Chapter 1 is played start to goal.
## The host must complete it, the client must see "complete", then the host leaves and the client
## must land on the title with a message. Prints `NET_CHECK PASS|FAIL <role> <why>` and exits 0 / 1.

const Registry = preload("res://scripts/chapters/registry.gd")
const LevelData = preload("res://scripts/level/level_data.gd")
const DrawingState = preload("res://scripts/core/drawing_state.gd")
const WATCHDOG_SECONDS := 420.0

var main: Node
var role := ""
var me := ""  ## the player this machine controls
var _acks := {}  ## host: chapter id -> missing node count the client reported
var _client_saw := ""
var _acked_serial := -1
var _done := false


func _ready() -> void:
	main = get_parent()
	var args := OS.get_cmdline_user_args()
	var flag := args.find("--net-check")
	role = args[flag + 1] if args.size() > flag + 1 else ""
	me = "p1" if role == "host" else "p2"
	Engine.max_fps = 120
	get_tree().create_timer(WATCHDOG_SECONDS).timeout.connect(
		func(): _finish(false, "watchdog: still running after %d s (state %s)" % [WATCHDOG_SECONDS, main.state]))
	_run.call_deferred()


func _run() -> void:
	await _frames(10)
	match role:
		"host":
			await _host()
		"client":
			await _client()
		_:
			_finish(false, "usage: --net-check host|client")


func _host() -> void:
	await _key(KEY_DOWN)
	await _key(KEY_ENTER)  # title: "Host a LAN game"
	if main.state != "host_wait":
		return _finish(false, "could not host: " + main.title_message)
	if not await _until(func(): return main.state == "select", 60 * 60):
		return _finish(false, "no client connected")
	for id in Registry.ids():
		_pick(id)
		if not await _until(func(): return _acks.has(id), 60 * 10):
			return _finish(false, "client never loaded " + id)
		if _acks[id] != 0:
			return _finish(false, "%s: %d synced nodes missing on the client" % [id, _acks[id]])
	print("NET_CHECK every chapter mirrors on the client: ", ", ".join(Registry.ids()))
	_pick("ch1")
	await _key(KEY_SPACE)  # Wren joins
	if not await _until(func(): return main.joined["p1"] and main.joined["p2"], 60 * 20):
		return _finish(false, "Ollie never joined")
	await _key(KEY_ENTER)
	if main.state != "playing":
		return _finish(false, "START didn't begin play")
	if not await _play():
		return
	if not await _until(func(): return main.state == "complete", 60 * 10):
		return _finish(false, "chapter didn't complete on the host")
	if not await _until(func(): return _client_saw == "complete", 60 * 10):
		return _finish(false, "client never reported the results screen")
	var gs: Node = main.level.game_state
	print("NET_CHECK chapter 1 online: %.1f s, %d respawns" % [gs.elapsed, gs.respawns])
	main._leave_online("")
	await _frames(30)
	_finish(true, "Chapter 1 completed online")


func _client() -> void:
	await _key(KEY_DOWN)
	await _key(KEY_DOWN)
	await _key(KEY_ENTER)  # title: "Join a LAN game"
	if main.state != "address":
		return _finish(false, "no address screen")
	await _key(KEY_ENTER)  # the default address, 127.0.0.1
	if not await _until(func(): return main.state == "playing", 60 * 120):
		return _finish(false, "never started playing (state %s)" % main.state)
	if not await _play():
		return
	if not await _until(func(): return main.state == "complete", 60 * 10):
		return _finish(false, "never saw the results")
	if not main.hud.panel_text().contains("complete"):
		return _finish(false, "results panel says: " + main.hud.panel_text())
	_saw.rpc_id(1, "complete")
	if not await _until(func(): return main.state == "title" and main.title_message.contains("disconnected"), 60 * 15):
		return _finish(false, "host leaving didn't return to the title with a message")
	_finish(true, "saw complete, then the disconnect: " + main.title_message)


func _physics_process(_delta: float) -> void:
	if role != "client" or main.net.mode != "client":
		return
	if main.applied_serial != _acked_serial:
		_acked_serial = main.applied_serial
		_ack.rpc_id(1, main.level.id, main.last_missing)
	if main.state == "join" and not main.joined["p2"] and not _pressing_join:
		_press_join()


var _pressing_join := false


func _press_join() -> void:
	_pressing_join = true
	await _key(KEY_SPACE)
	await _frames(20)
	_pressing_join = false


func _pick(id: String) -> void:
	main.chapter_id = id
	main._new_level()
	main._set_state("join")


@rpc("any_peer", "call_remote", "reliable")
func _ack(id: String, missing: int) -> void:
	_acks[id] = missing


@rpc("any_peer", "call_remote", "reliable")
func _saw(what: String) -> void:
	_client_saw = what


# --- Chapter 1, played by whichever player this machine controls

func _play() -> bool:
	for room in [_room1, _room2, _room3, _room4]:
		if not await room.call():
			return false
	var goal_z: float = LevelData.chapter_one()["goal_z"]
	var at_goal := func(): return main.state == "complete" or _player(me).global_position.z <= goal_z
	if not await _walk_until(at_goal, true):
		return _step_failed("reach the goal")
	return true


func _room1() -> bool:
	return await _bridge("caterpillar_1", _spawn_z(1))


func _room2() -> bool:
	var bird: Node = _drawing("bird")
	if not await _walk_to(bird.low.z + 2.6):
		return _step_failed("reach the bird")
	if me == "p1":
		await _tap("tool")
	if not await _until(func(): return not bird.is_outline(), 600):
		return _step_failed("bird colored")
	if not await _walk_until(func(): return _player(me).standing_on == bird, true):
		return _step_failed("board the bird")
	if me == "p2":
		if not await _until(func(): return _player("p1").standing_on == bird, 900):
			return _step_failed("Wren aboard")
		await _tap("tool")
		if not await _until(func(): return bird.state.is_moving(), 120):
			return _step_failed("bird awake")
		if not await _until(func(): return bird.motion.progress() >= 1.0, 900):
			return _step_failed("bird at the top")
		await _tap("tool")
	if not await _until(func(): return bird.state.state == DrawingState.State.FROZEN, 1200):
		return _step_failed("bird frozen at the top")
	return await _walk_to(_spawn_z(2))


func _room3() -> bool:
	for i in 3:
		if not await _bridge("caterpillar_%d" % (i + 2), _spawn_z(3 + i)):
			return false
	return true


func _room4() -> bool:
	var cloud: Node = _drawing("cloud")
	if not await _walk_to(cloud.position.z + 6.0):
		return _step_failed("reach the cloud")
	if me == "p1":
		await _tap("tool")
	else:
		if not await _until(func(): return not cloud.is_outline(), 600):
			return _step_failed("cloud colored")
		await _tap("tool")
	var grown := func(): return main.level.flowers.all(func(f): return f.is_fully_grown())
	if not await _until(grown, 1200):
		return _step_failed("flowers grown")
	return true


## Wren colors the caterpillar; Ollie wakes it and freezes it at full length; then both cross.
func _bridge(cat_name: String, land_z: float) -> bool:
	var cat: Node = _drawing(cat_name)
	if not await _walk_to(cat.tail.z + 1.0):
		return _step_failed("reach " + cat_name)
	if me == "p1":
		await _tap("tool")
	else:
		if not await _until(func(): return not cat.is_outline(), 900):
			return _step_failed(cat_name + " colored")
		await _tap("tool")
		if not await _until(func(): return cat.state.is_moving() and cat.motion.progress() >= 0.97, 600):
			return _step_failed(cat_name + " stretched")
		await _tap("tool")
	if not await _until(func(): return cat.state.state == DrawingState.State.FROZEN, 1200):
		return _step_failed(cat_name + " frozen")
	if not await _walk_to(land_z, true):
		return _step_failed("cross " + cat_name)
	return true


# --- input and waiting helpers (this machine's own controls are always the p1_* actions)

func _player(id: String) -> Node:
	return main.level.players[id]


func _drawing(drawing_name: String) -> Node:
	return main.level.by_name[drawing_name]


func _spawn_z(checkpoint: int) -> float:
	return main.level.game_state.checkpoints[checkpoint]["p1"].z


func _on_floor() -> bool:
	var p := _player(me)
	return p.is_on_floor() if role == "host" else p.get_meta("net_on_floor", false)


func _walk_to(target_z: float, hop := false) -> bool:
	return await _walk_until(func(): return _player(me).global_position.z <= target_z, hop)


func _walk_until(done: Callable, hop := false, max_frames := 1500) -> bool:
	Input.action_press("p1_forward")
	var jump_held := false
	var reached := false
	for i in max_frames:
		if done.call():
			reached = true
			break
		if hop:
			if jump_held:
				Input.action_release("p1_jump")
				jump_held = false
			elif _on_floor():
				Input.action_press("p1_jump")
				jump_held = true
		await _frames(1)
	Input.action_release("p1_forward")
	Input.action_release("p1_jump")
	await _frames(20)  # settle
	return reached


func _tap(suffix: String) -> void:
	Input.action_press("p1_" + suffix)
	await _frames(3)
	Input.action_release("p1_" + suffix)
	await _frames(3)


func _until(condition: Callable, max_frames: int) -> bool:
	for i in max_frames:
		if _done:
			return false
		if condition.call():
			return true
		await _frames(1)
	return condition.call()


func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame


func _key(keycode: Key) -> void:
	for pressed in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = keycode
		e.keycode = keycode
		e.pressed = pressed
		Input.parse_input_event(e)
		await _frames(2)


func _step_failed(step: String) -> bool:
	var p := _player(me)
	_finish(false, "%s: step failed: %s (at %s, respawns %d)" % [me, step, p.global_position, main.level.game_state.respawns])
	return false


func _finish(passed: bool, why: String) -> void:
	if _done:
		return
	_done = true
	print("NET_CHECK %s %s %s" % ["PASS" if passed else "FAIL", role, why])
	get_tree().quit(0 if passed else 1)
