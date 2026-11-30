extends Node3D
## The Scribble Beast, Chapter 1's boss. It is afraid of the dark. Wren colors the arena lamps and
## Ollie wakes them to shine; every KNOCK_INTERVAL seconds while any lamp shines, the beast knocks
## the longest-lit one over (it fades back to an outline). With LAMPS_TO_CALM lamps shining at once
## for CALM_NEEDED seconds in total it grows drowsy and the giant nightlight appears (orange ▲).
## Wren colors it, Ollie wakes it: the beast falls asleep and the gate to the goal opens.
## Online: group "net_sync" + net_get/net_set (phase, calm, gate).

signal drowsy
signal calmed

const KNOCK_INTERVAL := 4.0
const LAMPS_TO_CALM := 2     ## = Wren's crayon limit: both her drawings must be shining lamps
const CALM_NEEDED := 5.0
const RADIUS := 1.8
const Looks = preload("res://scripts/render/looks.gd")

enum Phase { ANGRY, DROWSY, CALM }

var lamps: Array = []
var nightlight: Node
var gate: StaticBody3D
var phase := Phase.ANGRY
var calm_time := 0.0
var knocks := 0
var _clock := 0.0
var _knock_timer := 0.0
var _lit_since := {}
var _pulse := 0.0
var _look: Node3D
var _zzz: Label3D
var _meter: Label3D


func _init(lamps_: Array = [], nightlight_: Node = null, gate_: StaticBody3D = null) -> void:
	lamps = lamps_
	nightlight = nightlight_
	gate = gate_


func _ready() -> void:
	add_to_group("net_sync")
	var body := StaticBody3D.new()
	body.collision_layer = 1
	var shape := CollisionShape3D.new()
	var sphere_shape := SphereShape3D.new()
	sphere_shape.radius = RADIUS
	shape.shape = sphere_shape
	shape.position.y = RADIUS
	body.add_child(shape)
	add_child(body)
	_look = Node3D.new()
	_look.position.y = RADIUS
	add_child(_look)
	# a ball of scribbles: rings at fixed tilts around a dark core
	_look.add_child(_mesh(_sphere(RADIUS * 0.85), "graphite", Vector3.ZERO))
	var tilts := [Vector3(0.3, 0, 0.2), Vector3(-0.6, 0.4, 0.9), Vector3(1.1, -0.3, -0.4), Vector3(0.2, 1.2, -1.0), Vector3(-1.0, 0.8, 0.3)]
	for t in tilts:
		var torus := TorusMesh.new()
		torus.inner_radius = RADIUS * 0.85
		torus.outer_radius = RADIUS * 1.0
		var ring := _mesh(torus, "ch5.Graphite Dark", Vector3.ZERO)
		ring.rotation = t
		_look.add_child(ring)
	# eyes look back toward the arena entrance (+Z), where the players come in
	for side in [-1.0, 1.0]:
		_look.add_child(_mesh(_sphere(0.32), "paper", Vector3(side * 0.6, 0.5, RADIUS * 0.85)))
		_look.add_child(_mesh(_sphere(0.14), "ch1.Apple Red", Vector3(side * 0.6, 0.5, RADIUS * 0.85 + 0.25)))
	_meter = Label3D.new()
	_meter.font_size = 96
	_meter.outline_size = 20
	_meter.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_meter.no_depth_test = true
	_meter.modulate = Palette.color("graphite")
	_meter.outline_modulate = Palette.color("paper")
	_meter.position = Vector3(0, RADIUS * 2.0 + 1.2, 0)
	add_child(_meter)
	_zzz = Label3D.new()
	_zzz.text = "Zzz"
	_zzz.font_size = 160
	_zzz.outline_size = 24
	_zzz.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_zzz.modulate = Palette.color("ollie")
	_zzz.outline_modulate = Palette.color("paper")
	_zzz.position = Vector3(1.2, RADIUS * 2.4, 0)
	_zzz.visible = false
	add_child(_zzz)
	if nightlight != null:
		nightlight.enabled = false
		nightlight.visible = false  # appears when the beast grows drowsy
	_update_meter()


func shining_count() -> int:
	return lamps.filter(func(l): return l.is_shining()).size()


func is_calm() -> bool:
	return phase == Phase.CALM


func _physics_process(delta: float) -> void:
	_clock += delta
	for lamp in lamps:
		if lamp.is_shining():
			if not _lit_since.has(lamp):
				_lit_since[lamp] = _clock
		else:
			_lit_since.erase(lamp)
	match phase:
		Phase.ANGRY:
			if _lit_since.size() >= LAMPS_TO_CALM:
				calm_time += delta
			if calm_time >= CALM_NEEDED:
				_set_phase(Phase.DROWSY)
				return
			_knock_timer = _knock_timer + delta if not _lit_since.is_empty() else 0.0
			if _knock_timer >= KNOCK_INTERVAL:
				_knock_timer = 0.0
				_knock_oldest()
		Phase.DROWSY:
			if nightlight.is_shining():
				_set_phase(Phase.CALM)
	_pulse = maxf(_pulse - delta * 3.0, 0.0)
	var base_scale := 1.0 if phase == Phase.ANGRY else 0.8
	_look.scale = Vector3.ONE * (base_scale + _pulse * 0.25)
	_update_meter()


## Floating text over the beast: how calm it is, then what to do next.
func _update_meter() -> void:
	match phase:
		Phase.ANGRY:
			_meter.text = "Calm %d%%" % int(100.0 * calm_time / CALM_NEEDED)
		Phase.DROWSY:
			_meter.text = "Sleepy... the nightlight!"
		Phase.CALM:
			_meter.text = ""


func _knock_oldest() -> void:
	var oldest: Node = null
	for lamp in _lit_since:
		if oldest == null or _lit_since[lamp] < _lit_since[oldest]:
			oldest = lamp
	if oldest == null:
		return
	_lit_since.erase(oldest)
	oldest.fade()
	knocks += 1
	_pulse = 1.0
	var to: Vector3 = oldest.global_position - global_position
	_look.rotation.y = atan2(to.x, to.z)  # turn its eyes (+Z) toward the lamp it swats


func _set_phase(p: Phase) -> void:
	phase = p
	match p:
		Phase.DROWSY:
			nightlight.enabled = true
			nightlight.visible = true
			_look.rotation.y = 0.0
			drowsy.emit()
		Phase.CALM:
			_open_gate()
			calmed.emit()
	_zzz.visible = p == Phase.CALM


func _open_gate() -> void:
	if gate == null:
		return
	gate.visible = false
	for child in gate.get_children():
		if child is CollisionShape3D:
			child.disabled = true


func net_get() -> Dictionary:
	return {"phase": phase, "calm": calm_time}


func net_set(d: Dictionary) -> void:
	calm_time = d["calm"]
	if d["phase"] != phase:
		if d["phase"] == Phase.CALM:
			_open_gate()
		phase = d["phase"]
		_zzz.visible = phase == Phase.CALM
	_update_meter()


func _mesh(mesh: Mesh, key: String, offset: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = Looks.toon(key)
	mi.position = offset
	return mi


static func _sphere(r: float) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	return m
