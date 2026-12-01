extends Node
## Placeholder sound effects, generated in code (no audio files): short paper-and-crayon blips.
## bind(level) listens to the level's signals. Every sound is an event string, "sfx <name>" or
## "sfx <name> <p1|p2>"; per-player sounds are pitched per player (Wren higher and brighter,
## Ollie lower and rounder) so the two can be told apart.
## Only a running level makes sounds: nothing plays while it's paused, and an online client (whose
## level never runs; its signals fire as snapshots are applied) plays only what the host forwards.
## Online: main.gd sends `forwarded` events through the net event path and hands received ones to
## play_event().

signal forwarded(event: String)  ## a sound this machine's simulation made (the host sends it on)

const RATE := 22050
const POOL := 6            ## voices; when all are busy the oldest is cut off
const PEAK := 0.8          ## every generated sound is normalized to this sample peak
const VOLUME_DB := -14.0   ## headroom: POOL voices at PEAK at this volume sum to at most 1.0
const BUS := "Sfx"         ## routed through a hard limiter as a second guard (desktop; see notes)
## name -> [notes, noise]. A note is [start Hz, end Hz, seconds]; 0 Hz is a rest. noise 0..1 adds crayon scratch.
const SOUNDS := {
	"jump": [[[330, 660, 0.11]], 0.1],
	"dash": [[[520, 240, 0.15]], 0.7],
	"land": [[[170, 110, 0.07]], 0.45],
	"tool": [[[523, 523, 0.05], [784, 784, 0.07]], 0.1],
	"ping": [[[1046, 1046, 0.05], [0, 0, 0.03], [1046, 1046, 0.06]], 0.05],
	"downed": [[[440, 200, 0.32]], 0.15],
	"revive": [[[392, 392, 0.07], [523, 523, 0.07], [659, 659, 0.13]], 0.05],
	"respawn": [[[220, 880, 0.2]], 0.25],
	"success": [[[523, 523, 0.07], [659, 659, 0.07], [784, 784, 0.16]], 0.05],
	"checkpoint": [[[784, 784, 0.08], [1175, 1175, 0.22]], 0.05],
	"complete": [[[523, 523, 0.1], [659, 659, 0.1], [784, 784, 0.1], [1046, 1046, 0.4]], 0.05],
}
## Gadget signals that mean "something worked" (a bell rings, a gate or bridge opens, a ring is passed...).
const SUCCESS_SIGNALS := ["rang", "pressed", "sunk", "was_cut", "stroke_done", "calmed", "ring_passed", "landed", "activated"]

var played: Array[String] = []  ## every sound played, in order (tests read this instead of listening)
var _players: Array[AudioStreamPlayer] = []
var _streams := {}  ## "name voice" -> AudioStreamWAV, built on first use
var _next := 0
var _level: Node
var _woke := {}  ## drawing / paint shape -> was awake (painted) at its last state_changed
var _respawn_frame := {}  ## voice -> physics frame of its last respawn sound


func _ready() -> void:
	_ensure_bus()
	for i in POOL:
		var player := AudioStreamPlayer.new()
		player.bus = BUS
		player.volume_db = VOLUME_DB
		add_child(player)
		_players.append(player)



func bind(level: Node) -> void:
	_level = level
	_woke.clear()
	for id in level.players:
		var p: Node = level.players[id]
		p.jumped.connect(_local.bind("jump", id))
		p.dashed.connect(_local.bind("dash", id))
		p.landed.connect(_local.bind("land", id))
		p.pinged.connect(_local.bind("ping", id))
		p.tool_used.connect(func(_target): _local("tool", id))
		p.downed_changed.connect(func(down: bool): _local("downed" if down else "revive", id))
	var gs: Node = level.game_state
	gs.respawned.connect(func(p: Node): _local("respawn", p.player_id))
	gs.checkpoint_reached.connect(func(_index): _local("checkpoint"))
	gs.chapter_completed.connect(_local.bind("complete"))
	for node in level.find_children("*", "", true, false):
		if node in level.players.values():
			continue
		for sig in SUCCESS_SIGNALS:
			if node.has_signal(sig):
				node.connect(sig, _success)
		if node.has_signal("state_changed") and ("painted" in node or "state" in node):
			_woke[node] = _is_awake(node)
			node.state_changed.connect(_on_state_changed.bind(node))


## Plays an "sfx ..." event (other net events are ignored).
func play_event(event: String) -> void:
	var parts := event.split(" ")
	if parts.size() < 2 or parts[0] != "sfx" or not SOUNDS.has(parts[1]):
		return
	var voice := parts[2] if parts.size() > 2 else ""
	played.append(event)
	var player := _players[_next]
	for i in POOL:  # prefer an idle voice; otherwise cut off the oldest
		var candidate := _players[(_next + i) % POOL]
		if not candidate.playing:
			player = candidate
			break
	_next = (_players.find(player) + 1) % POOL
	player.stream = stream(parts[1], voice)
	# The Dummy driver (headless runs, no audio device) has nothing to play into, and a run that quits
	# faster than real time would leave its playbacks mid-mix (leaked at exit).
	if AudioServer.get_driver_name() != "Dummy":
		player.play()


func stream(sound: String, voice := "") -> AudioStreamWAV:
	var key := sound + " " + voice
	if not _streams.has(key):
		_streams[key] = synth(sound, voice)
	return _streams[key]


func _local(sound: String, voice := "") -> void:
	if _level == null or not _level.can_process():
		return  # paused, or an online client's mirrored level
	var frame := Engine.get_physics_frames()
	if sound == "respawn":
		_respawn_frame[voice] = frame
	elif sound == "revive" and _respawn_frame.get(voice, -1) == frame:
		return  # both were down and respawned: the respawn sound says it
	var event := "sfx " + sound + ("" if voice == "" else " " + voice)
	play_event(event)
	forwarded.emit(event)


func _success(_a = null, _b = null) -> void:
	_local("success")


func _on_state_changed(node: Node) -> void:
	var awake := _is_awake(node)
	if awake and not _woke.get(node, false):
		_local("success")
	_woke[node] = awake


static func _is_awake(node: Node) -> bool:
	if "painted" in node:
		return node.painted
	return node.state is RefCounted and node.state.is_moving()


## One sound as 16-bit mono samples. Wren's voice is a triangle a major third up, Ollie's a sine a
## minor third down, shared cues a triangle at the written pitch; a filtered noise adds crayon scratch.
static func synth(sound: String, voice := "") -> AudioStreamWAV:
	var spec: Array = SOUNDS[sound]
	var pitch: float = {"p1": 1.26, "p2": 0.84}.get(voice, 1.0)
	var noise: float = spec[1]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(sound)
	var samples := PackedFloat32Array()
	var phase := 0.0
	var scratch := 0.0
	for note in spec[0]:
		var count := int(note[2] * RATE)
		for i in count:
			var t := float(i) / count
			var freq: float = lerpf(note[0], note[1], t) * pitch
			if freq <= 0.0:
				samples.append(0.0)
				continue
			phase = fmod(phase + freq / RATE, 1.0)
			var tone := sin(TAU * phase) if voice == "p2" else 4.0 * absf(phase - 0.5) - 1.0
			scratch += (rng.randf_range(-1.0, 1.0) - scratch) * 0.35
			var envelope := minf(1.0, i / (0.004 * RATE)) * pow(1.0 - t, 1.5)  # soft attack, decays to 0
			samples.append((tone * (1.0 - noise) + scratch * 2.0 * noise) * envelope)
	var peak := 0.0
	for s in samples:
		peak = maxf(peak, absf(s))
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		data.encode_s16(i * 2, int(samples[i] / peak * PEAK * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.stereo = false
	wav.data = data
	return wav


static func _ensure_bus() -> void:
	if AudioServer.get_bus_index(BUS) != -1:
		return
	AudioServer.add_bus()
	var index := AudioServer.bus_count - 1
	AudioServer.set_bus_name(index, BUS)
	AudioServer.set_bus_send(index, "Master")
	var limiter := AudioEffectHardLimiter.new()
	limiter.ceiling_db = -1.0
	AudioServer.add_bus_effect(index, limiter)
