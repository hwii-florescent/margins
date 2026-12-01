extends "res://tests/support/test_case.gd"
## Placeholder sound: each game event plays its sound (counted through Sfx.played, not heard),
## offline and on an online client; nothing plays while paused; nothing clips.

const Sim = preload("res://tests/support/sim.gd")
const Sfx = preload("res://scripts/audio/sfx.gd")
const Registry = preload("res://scripts/chapters/registry.gd")
const MAIN := preload("res://scenes/main.tscn")
const FollowCamera = preload("res://scripts/render/follow_camera.gd")

const EVERY_SOUND := ["sfx jump p1", "sfx land p1", "sfx dash p2", "sfx tool p1", "sfx ping p2", "sfx downed p2",
	"sfx revive p2", "sfx respawn p1", "sfx checkpoint", "sfx success", "sfx complete"]


func _sfx(level: Node) -> Node:
	var sfx: Node = own(Sfx.new())
	sfx.bind(level)
	return sfx


func _tap(action: String) -> void:
	Input.action_press(action)
	await wait_physics_frames(2)
	Input.action_release(action)
	await wait_physics_frames(2)


## Plays every event on a running Chapter 1 level, with the controls where there are controls,
## checking after each that `sfx` played its sound.
func _play_every_event(level: Node, sfx: Node) -> void:
	var p1: Node = level.players["p1"]
	var p2: Node = level.players["p2"]
	var gs: Node = level.game_state
	await wait_physics_frames(10)
	var heard := func(event: String) -> bool: return sfx.played.has(event)
	await _tap("p1_jump")
	assert_true(heard.call("sfx jump p1"), "jump")
	assert_false(heard.call("sfx land p1"), "no landing sound while still in the air")
	await wait_physics_frames(60)
	assert_true(heard.call("sfx land p1"), "landing after the jump")
	await _tap("p2_dash")
	assert_true(heard.call("sfx dash p2"), "dash")
	await _tap("p1_tool")
	assert_true(heard.call("sfx tool p1"), "tool use")
	await _tap("p2_ping")
	assert_true(heard.call("sfx ping p2"), "ping")
	p2.knock_down()
	assert_true(heard.call("sfx downed p2"), "downed")
	p1.teleport(p2.global_position + Vector3(0.6, 0.0, 0.0))
	Input.action_press("p1_grab")
	await wait_physics_frames(140)
	Input.action_release("p1_grab")
	assert_false(p2.downed, "Wren revived Ollie")
	assert_true(heard.call("sfx revive p2"), "revive complete")
	p1.teleport(p1.global_position + Vector3(0, -30, 0))
	await wait_physics_frames(3)
	assert_true(heard.call("sfx respawn p1"), "respawn")
	gs.reach_checkpoint(1)
	assert_true(heard.call("sfx checkpoint"), "checkpoint")
	var cat: Node = level.by_name["caterpillar_1"]
	cat.color()
	assert_false(heard.call("sfx success"), "coloring in isn't the wake-up cue")
	cat.toot()
	assert_true(heard.call("sfx success"), "a drawing waking up")
	gs.complete()
	assert_true(heard.call("sfx complete"), "chapter complete")


func test_every_event_plays_its_sound() -> void:
	var sim := Sim.new(self)
	sim.build()
	var sfx := _sfx(sim.level)
	await _play_every_event(sim.level, sfx)
	for event in EVERY_SOUND:
		assert_true(sfx.played.has(event), event)


func test_gadgets_cue_the_success_sound() -> void:
	var ch3: Node = own(Registry.build("ch3"))
	var sfx := _sfx(ch3)
	var bell: Node = ch3.find_children("*", "", true, false).filter(func(n): return n.has_signal("rang"))[0]
	bell.rang.emit()
	assert_eq(sfx.played, ["sfx success"] as Array[String], "the bell rings")
	var ch1: Node = own(Registry.build("ch1"))
	sfx.bind(ch1)
	ch1.get_node("SetPiece/Rocket").ring_passed.emit(0)  # a signal with an argument
	assert_eq(sfx.played.size(), 2, "a rocket ring passed")
	var ch6: Node = own(Registry.build("ch6"))
	sfx.bind(ch6)
	var shape: Node = ch6.find_children("*", "", true, false).filter(func(n): return "painted" in n and not n.painted)[0]
	shape.painted = true
	shape._refresh()
	assert_eq(sfx.played.size(), 3, "a shape painted in")



func test_prologue_and_chapter_four_and_five_gadgets_cue_the_success_sound() -> void:
	var prologue: Node = own(Registry.build("prologue"))
	var sfx := _sfx(prologue)
	var plate: Node = prologue.find_children("*", "", true, false).filter(func(n): return n.has_signal("activated") and "pressed" in n)[0]
	prologue.players["p1"].teleport(plate.global_position + Vector3(0, 0.1, 0))
	await wait_physics_frames(5)
	assert_true(sfx.played.has("sfx success"), "a floor switch pressed: " + str(sfx.played))
	var ch4: Node = own(Registry.build("ch4"))
	sfx.bind(ch4)
	sfx.played.clear()
	var block: Node = ch4.find_children("*", "", true, false).filter(func(n): return n.has_method("toggle") and "solid" in n)[0]
	for i in 4:
		block.toggle()
	assert_eq(sfx.played, ["sfx success"] as Array[String], "an ink block clicked: once, not per toggle")
	var ch5: Node = own(Registry.build("ch5"))
	sfx.bind(ch5)
	sfx.played.clear()
	var line: Node = ch5.find_children("*", "", true, false).filter(func(n): return n.has_method("ink") and n.has_method("sketch"))[0]
	line.sketch(1.0)
	line.ink()
	assert_eq(sfx.played, ["sfx success"] as Array[String], "a line inked for good")
	ch5.find_children("*", "", true, false).filter(func(n): return "swapped" in n)[0].swap()
	assert_eq(sfx.played.size(), 2, "the tools traded")


func test_both_down_respawn_plays_respawn_not_revive() -> void:
	var sim := Sim.new(self)
	sim.build()
	var sfx := _sfx(sim.level)
	await wait_physics_frames(5)
	sim.player("p1").knock_down()
	sim.player("p2").knock_down()
	assert_true(sfx.played.has("sfx respawn p1") and sfx.played.has("sfx respawn p2"), str(sfx.played))
	assert_false(sfx.played.has("sfx revive p1") or sfx.played.has("sfx revive p2"), str(sfx.played))


func test_no_sounds_while_paused() -> void:
	var sim := Sim.new(self)
	sim.build()
	var sfx := _sfx(sim.level)
	await wait_physics_frames(5)
	sim.level.process_mode = Node.PROCESS_MODE_DISABLED
	await _tap("p1_jump")
	sim.player("p2").knock_down()
	sim.level.game_state.reach_checkpoint(1)
	assert_eq(sfx.played.size(), 0, "paused: " + str(sfx.played))
	sim.level.process_mode = Node.PROCESS_MODE_INHERIT
	sim.level.game_state.reach_checkpoint(2)
	assert_eq(sfx.played, ["sfx checkpoint"] as Array[String], "running again")


func test_nothing_clips() -> void:
	var sfx: Node = own(Sfx.new())
	assert_true(Sfx.POOL * Sfx.PEAK * db_to_linear(Sfx.VOLUME_DB) <= 1.0, "every voice at full peak sums to 1.0 or less")
	assert_eq(sfx.get_children().filter(func(c): return c is AudioStreamPlayer).size(), Sfx.POOL, "a fixed pool of voices")
	var bus := AudioServer.get_bus_index(Sfx.BUS)
	assert_true(bus != -1 and AudioServer.get_bus_effect(bus, 0) is AudioEffectHardLimiter, "a limiter on the sfx bus")
	for sound in Sfx.SOUNDS:
		for voice in ["", "p1", "p2"]:
			var data: PackedByteArray = sfx.stream(sound, voice).data
			var peak := 0
			for i in range(0, data.size(), 2):
				peak = maxi(peak, absi(data.decode_s16(i)))
			assert_true(peak <= int(Sfx.PEAK * 32767.0) and peak > 16000, "%s %s peak %d" % [sound, voice, peak])
	for i in Sfx.POOL + 3:  # more at once than there are voices
		sfx.play_event("sfx success")
	assert_eq(sfx.played.size(), Sfx.POOL + 3)


func test_wren_and_ollie_sound_different() -> void:
	var crossings := func(wav: AudioStreamWAV) -> float:
		var n := 0
		var last := 0
		for i in range(0, wav.data.size(), 2):
			var s := wav.data.decode_s16(i)
			if s != 0 and last != 0 and (s > 0) != (last > 0):
				n += 1
			if s != 0:
				last = s
		return n / (wav.data.size() / 2.0)
	for sound in ["jump", "tool", "downed"]:
		var wren: float = crossings.call(Sfx.synth(sound, "p1"))
		var ollie: float = crossings.call(Sfx.synth(sound, "p2"))
		assert_true(wren > ollie * 1.3, "%s: Wren is pitched higher (%.4f vs %.4f)" % [sound, wren, ollie])


func _main() -> Node:
	var main: Node = own(MAIN.instantiate())
	await wait_physics_frames(3)
	return main


## The host's main sends each sound it plays through the net event path; the client's main plays
## what arrives and nothing from its own mirrored level. (ENet itself is covered by the online test.)
func test_online_client_plays_the_hosts_sounds() -> void:
	InputSetup.reset_pads()
	FollowCamera.capture_mouse(false)
	var host := await _main()
	var client := await _main()
	assert_true(host.sfx.forwarded.is_connected(host.net.send_event), "the host sends its sounds")
	host.joined = {"p1": true, "p2": true}
	host._set_state("playing")
	var sent: Array[String] = []
	host.sfx.forwarded.connect(sent.append)
	client.net.mode = "client"  # mirrors only, like a joined machine (no network needed for this part)
	client._new_level()
	client._set_state("playing")
	await _play_every_event(host.level, host.sfx)
	# The client's mirror changing state (as snapshots do) must not make sounds of its own.
	var mirror: Node = client.level.by_name["caterpillar_1"]
	mirror.net_set(host.level.by_name["caterpillar_1"].net_get())
	client.level.game_state.checkpoint_reached.emit(1)
	assert_eq(client.sfx.played.size(), 0, "no sounds from the mirrored level: " + str(client.sfx.played))
	for event in sent:
		client.net.event_received.emit(event)  # what NetSession emits when the host's event arrives
	client.net.event_received.emit("kazoo")  # other net events aren't sounds
	assert_eq(client.sfx.played, sent, "the client plays exactly what the host sent")
	for event in EVERY_SOUND:
		assert_true(client.sfx.played.has(event), "client hears " + event)
	client.net.mode = ""
