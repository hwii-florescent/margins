extends Node
## Two-process LAN check, started by tools/run-online-test.sh as
## `godot --headless --path game -- --net-check host|client` (main.gd adds this node as "NetCheck").
## The host plays Wren and the client plays Ollie, each with its own machine's controls (pressed
## through Input.action_press, exactly like a player's keys). First every registry chapter is loaded
## on the client and must mirror with no missing nodes; then Chapter 1 is played start to goal.
## The host must complete it, the client must see "complete", then the host leaves and the client
## must land on the title with a message. The pause menu is played through on the way: at the start
## Ollie pauses from the client (Esc) and picks Restart from checkpoint (Down, A), Wren pauses with a pad's
## START and Ollie resumes with pad Back (the host's clock must stand still meanwhile); after the results
## the host plays again, pauses and quits, and both must land on chapter select. Every snapshot packet (each chapter on the join screen, and
## the largest during Chapter 1) must fit Snapshot.PACKET_BUDGET, i.e. one ENet fragment. Prints `NET_CHECK PASS|FAIL <role> <why>` and exits 0 / 1.

const Registry = preload("res://scripts/chapters/registry.gd")
# Untyped on purpose: the full Chapter 1's constants (HIGH, ARENA_LAMP) don't exist in the prototype's.
var LevelData = load("res://scripts/level/level_data.gd")
const DrawingState = preload("res://scripts/core/drawing_state.gd")
const Snapshot = preload("res://scripts/net/snapshot.gd")
# Loaded by path: the prototype's Chapter 1 has no rocket or beast (and then rooms 5-7 are skipped).
var Rocket = load("res://scripts/game/rocket.gd") if ResourceLoader.exists("res://scripts/game/rocket.gd") else null
var ScribbleBeast = load("res://scripts/game/scribble_beast.gd") if ResourceLoader.exists("res://scripts/game/scribble_beast.gd") else null
const WATCHDOG_SECONDS := 420.0

var main: Node
var role := ""
var me := ""  ## the player this machine controls
var _acks := {}  ## host: chapter id -> missing node count the client reported
var _client_saw := ""
var _acked_serial := -1
var _done := false
var _largest_in_play := 0  ## host: biggest snapshot packet sent while playing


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
	var sizes: Array[String] = []
	for id in Registry.ids():
		_pick(id)
		if not await _until(func(): return _acks.has(id), 60 * 10):
			return _finish(false, "client never loaded " + id)
		if _acks[id] != 0:
			return _finish(false, "%s: %d synced nodes missing on the client" % [id, _acks[id]])
		sizes.append("%s %d" % [id, main.snapshot_bytes])
		if main.snapshot_bytes > Snapshot.PACKET_BUDGET:
			return _finish(false, "%s: snapshot packet %d bytes, over %d" % [id, main.snapshot_bytes, Snapshot.PACKET_BUDGET])
	print("NET_CHECK every chapter mirrors on the client: ", ", ".join(Registry.ids()))
	print("NET_CHECK snapshot packet bytes on the join screen: ", ", ".join(sizes))
	_pick("ch1")
	await _key(KEY_SPACE)  # Wren joins
	if not await _until(func(): return main.joined["p1"] and main.joined["p2"], 60 * 20):
		return _finish(false, "Ollie never joined")
	await _key(KEY_ENTER)
	if not main.state in ["playing", "paused"]:  # the client may pause at once
		return _finish(false, "START didn't begin play")
	if not await _pause_host():
		return
	if not await _play():
		return
	if not await _until(func(): return main.state == "complete", 60 * 10):
		return _finish(false, "chapter didn't complete on the host")
	if not await _until(func(): return _client_saw == "complete", 60 * 10):
		return _finish(false, "client never reported the results screen")
	var gs: Node = main.level.game_state
	print("NET_CHECK chapter 1 online: %.1f s, %d respawns, largest snapshot packet %d bytes" % [gs.elapsed, gs.respawns, _largest_in_play])
	if _largest_in_play > Snapshot.PACKET_BUDGET:
		return _finish(false, "a snapshot packet during play was %d bytes, over %d" % [_largest_in_play, Snapshot.PACKET_BUDGET])
	await _key(KEY_ENTER)  # play again
	await _key(KEY_ESCAPE)
	await _key(KEY_UP)  # Resume wraps round to Quit
	await _key(KEY_ENTER)
	if main.state != "select":
		return _finish(false, "Quit in the pause menu didn't go to chapter select (state %s)" % main.state)
	if not await _until(func(): return _client_saw == "select", 60 * 10):
		return _finish(false, "the client never followed the host to chapter select")
	print("NET_CHECK pause online: Quit took both to chapter select")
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
	if not await _pause_client():
		return
	if not await _play():
		return
	if not await _until(func(): return main.state == "complete", 60 * 10):
		return _finish(false, "never saw the results")
	if not main.hud.panel_text().contains("complete"):
		return _finish(false, "results panel says: " + main.hud.panel_text())
	_saw.rpc_id(1, "complete")
	if not await _until(func(): return main.state == "select", 60 * 20):
		return _finish(false, "the host's Quit didn't bring the client to chapter select (state %s)" % main.state)
	_saw.rpc_id(1, "select")
	if not await _until(func(): return main.state == "title" and main.title_message.contains("disconnected"), 60 * 15):
		return _finish(false, "host leaving didn't return to the title with a message")
	_finish(true, "saw complete, then the disconnect: " + main.title_message)


## Host half of the pause round: Ollie (the client) pauses and restarts, then Wren pauses and Ollie resumes.
func _pause_host() -> bool:
	var gs: Node = main.level.game_state
	if not await _until(func(): return main.state == "paused", 60 * 10):
		return _pause_failed("the client's Esc didn't pause the host")
	var clock: float = gs.elapsed
	var respawns: int = gs.respawns
	await _frames(30)  # the client waits longer than this before it picks
	if gs.elapsed != clock:
		return _pause_failed("the host's clock ran while paused")
	if not await _until(func(): return main.state == "playing", 60 * 10):
		return _pause_failed("the client's Restart from checkpoint didn't resume play")
	if gs.respawns != respawns + 2:
		return _pause_failed("Restart from checkpoint respawned %d players, not 2" % (gs.respawns - respawns))
	await _frames(30)  # so the client sees play resume before the next pause
	var pauses: int = main.log_lines.count("MARGINS_STATE paused")
	await _pad(JOY_BUTTON_START)
	if main.log_lines.count("MARGINS_STATE paused") != pauses + 1:  # the client may resume at once
		return _pause_failed("a pad's START didn't pause")
	if not await _until(func(): return main.state == "playing", 60 * 10):
		return _pause_failed("the client's pad Back didn't resume")
	print("NET_CHECK pause online: the client paused, restarted and resumed; the host's clock stood still")
	return true


## Client half: Esc pauses, Down + A restarts from the checkpoint, pad Back resumes the host's pause.
func _pause_client() -> bool:
	await _key(KEY_ESCAPE)
	if not await _until(func(): return main.state == "paused", 60 * 10):
		return _pause_failed("Esc on the client didn't pause both")
	if not main.hud.panel_text().contains("Leave the online game"):
		return _pause_failed("pause panel on the client says: " + main.hud.panel_text())
	await _frames(40)
	await _key(KEY_DOWN)
	if not await _until(func(): return main.pause_index == 1, 60 * 5):
		return _pause_failed("Down on the client didn't move the host's highlight")
	await _pad(JOY_BUTTON_A)
	if not await _until(func(): return main.state == "playing", 60 * 10):
		return _pause_failed("A on Restart from checkpoint didn't resume")
	if not await _until(func(): return main.state == "paused", 60 * 10):
		return _pause_failed("the host's START didn't pause the client too")
	await _pad(JOY_BUTTON_BACK)
	if not await _until(func(): return main.state == "playing", 60 * 10):
		return _pause_failed("pad Back on the client didn't resume")
	return true


func _pause_failed(why: String) -> bool:
	_finish(false, "pause: " + why)
	return false


func _physics_process(_delta: float) -> void:
	if role == "host" and main.state == "playing":
		_largest_in_play = maxi(_largest_in_play, main.snapshot_bytes)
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
	var rooms := [_room1, _room2, _room3, _room4]
	if _has_upper_rooms():
		rooms.append_array([_room5, _room6, _room7])
	for room in rooms:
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
	if _has_upper_rooms() and not await _walk_to(LevelData.chapter_one()["ledge_z"], true):
		return _step_failed("climb to the ledge")
	return true


## The full Chapter 1 (lamp room, rocket, boss) beyond the prototype's four rooms.
func _has_upper_rooms() -> bool:
	return main.level.by_name.has("lamp_1")


## Room 5: light the lamp (Wren colors, Ollie wakes) so the Erasers hide, then bridge the gap.
func _room5() -> bool:
	var lamp: Node = _drawing("lamp_1")
	if not await _walk_to(lamp.base.z + 3.0):
		return _step_failed("reach the lamp")
	if me == "p1":
		await _tap("tool")
	else:
		if not await _until(func(): return not lamp.is_outline(), 600):
			return _step_failed("lamp colored")
		await _tap("tool")
	if not await _until(func(): return lamp.is_shining(), 300):
		return _step_failed("lamp shining")
	return await _bridge("caterpillar_5", _spawn_z(7))


## The crayon rocket: both board; at every ring Wren colors the missing part, Ollie fires the booster.
func _room6() -> bool:
	var rocket: Node = main.level.get_node("SetPiece/Rocket")
	if not await _walk_to(rocket.path[0].z + 1.0):
		return _step_failed("board the rocket")
	if not await _until(func(): return rocket.phase == Rocket.Phase.FLYING, 600):
		return _step_failed("lift-off")
	for i in rocket.ring_count():
		if me == "p1":
			var part: Node = rocket.parts[i]
			if not await _until(func(): return part.enabled, 600):
				return _step_failed("part %d shows" % i)
			await _tap("tool")
		else:
			if not await _until(func(): return rocket.booster.enabled, 600):
				return _step_failed("booster ready %d" % i)
			await _tap("tool")
		if not await _until(func(): return rocket.leg > i or rocket.phase != Rocket.Phase.FLYING, 900):
			return _step_failed("ring %d" % i)
		if rocket.leg <= i:
			return _step_failed("missed ring %d" % i)
	if not await _until(func(): return rocket.phase == Rocket.Phase.LANDED, 900):
		return _step_failed("landing")
	return await _walk_to(_spawn_z(8))


## The Scribble Beast: keep both front lamps shining until it is drowsy, go round it to the
## nightlight, color and wake that, then walk through the gate.
func _room7() -> bool:
	var beast: Node = main.level.get_node("Boss/ScribbleBeast")
	var near: float = LevelData.chapter_one()["arena"]["near"]
	if not await _walk_to(near - LevelData.ARENA_LAMP.y + 3.0):
		return _step_failed("reach the arena")
	var front := [_drawing("lamp_2"), _drawing("lamp_3")]
	for i in 3600:
		if beast.phase != ScribbleBeast.Phase.ANGRY:
			break
		for lamp in front:
			if me == "p1" and lamp.is_outline():
				await _aim(lamp.aim_point())
				await _tap("tool")
				await _until(func(): return not lamp.is_outline(), 30)
			elif me == "p2" and not lamp.is_outline() and not lamp.is_shining():
				await _aim(lamp.aim_point())
				await _tap("tool")
				await _until(func(): return lamp.is_shining() or lamp.is_outline(), 30)
		await _frames(1)
	if beast.phase == ScribbleBeast.Phase.ANGRY:
		return _step_failed("beast drowsy")
	var nightlight: Node = _drawing("nightlight")
	var lane := 0 if me == "p1" else 1
	for waypoint in [[-4.5, -3.3, -5.0], [-4.5, -3.3, -13.0], [-2.4, -1.2, -13.0]]:
		if not await _walk_to_point(Vector3(waypoint[lane], LevelData.HIGH, near + waypoint[2])):
			return _step_failed("round the beast")
	if me == "p2" and not await _until(func(): return not nightlight.is_outline(), 900):
		return _step_failed("nightlight colored")
	await _aim(nightlight.aim_point())
	await _tap("tool")
	if not await _until(func(): return beast.is_calm(), 600):
		return _step_failed("beast asleep")
	var goal_z: float = LevelData.chapter_one()["goal_z"]
	for waypoint in [[-2.4, -1.2, near - 17.0], [-0.6, 0.6, goal_z]]:
		if main.state == "complete":
			break
		if not await _walk_to_point(Vector3(waypoint[lane], LevelData.HIGH, waypoint[2])):
			return _step_failed("through the gate")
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


## Walks this machine's player toward `point` (x/z) on the analog stick, easing off near it so
## the client's input lag can't make it circle the spot.
func _walk_to_point(point: Vector3, max_frames := 1500) -> bool:
	var reached := false
	for i in max_frames:
		var to: Vector3 = point - _player(me).global_position
		var flat := Vector2(to.x, to.z)
		_release_moves()
		if flat.length() <= 0.3 or main.state == "complete":
			reached = true
			break
		_press_dir(flat.normalized() * clampf(flat.length() * 1.5, 0.3, 1.0))
		await _frames(1)
	_release_moves()
	await _frames(20)
	return reached


## Turns to face `point` with a short nudge of the stick.
func _aim(point: Vector3) -> void:
	var to: Vector3 = point - _player(me).global_position
	_press_dir(Vector2(to.x, to.z).normalized())
	await _frames(3)
	_release_moves()
	await _frames(3)


func _press_dir(d: Vector2) -> void:
	if d.x > 0.0:
		Input.action_press("p1_right", d.x)
	elif d.x < 0.0:
		Input.action_press("p1_left", -d.x)
	if d.y < 0.0:
		Input.action_press("p1_forward", -d.y)
	elif d.y > 0.0:
		Input.action_press("p1_back", d.y)


func _release_moves() -> void:
	for dir in ["left", "right", "forward", "back"]:
		Input.action_release("p1_" + dir)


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


func _pad(button: JoyButton) -> void:
	for pressed in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = button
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
