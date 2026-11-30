extends Node3D
## The giant paintbrush both players ride. The steerer's move stick drives it over the course; it only
## rolls where there is ground or a painted shape under both its tip and its tail, so a blank gap stops it
## until the painter colors the shape in. Crossing the swap point swaps the seats. At the end, the final
## stroke fills only while BOTH players hold their tool; letting go resets it.
## Runs after the players each physics tick (priority) and pins them to their seats.

signal swapped
signal stroke_done

const Looks = preload("res://scripts/render/looks.gd")

const SPEED := 6.0            ## m/s along the course
const STRAFE_SPEED := 4.0     ## m/s sideways
const HALF_LENGTH := 1.6      ## tip / tail distance from the brush center
const STROKE_TIME := 1.5      ## seconds both players must hold RT together
const SEAT_HEIGHT := 0.9
const FRONT_SEAT := -0.85     ## painter sits over the bristles, steerer at the handle
const BACK_SEAT := 0.85

var level: Node3D
var grounds: Array = []       ## [{z0, z1, y}] always-solid white floors, full track width
var shapes: Array = []        ## paint_shape.gd nodes
var track_half_width := 5.0
var swap_z := -42.0
var final_z := -78.0
var steerer := "p1"
var painter := "p2"
var swapped_seats := false
var final := false
var done := false
var blocker := ""             ## name of the blank shape stopping the brush, if any
var _hold := 0.0
var _bristles: MeshInstance3D


func _init() -> void:
	add_to_group("net_sync")
	process_physics_priority = 10


func _ready() -> void:
	var handle := CylinderMesh.new()
	handle.top_radius = 0.22
	handle.bottom_radius = 0.3
	handle.height = 3.6
	var handle_mi := MeshInstance3D.new()
	handle_mi.mesh = handle
	handle_mi.material_override = Looks.toon("ch6.Gold Leaf")
	handle_mi.rotation.x = PI / 2.0
	handle_mi.position = Vector3(0, 0.55, 0.4)
	add_child(handle_mi)
	var tuft := SphereMesh.new()
	tuft.radius = 0.7
	tuft.height = 1.0
	_bristles = MeshInstance3D.new()
	_bristles.mesh = tuft
	_bristles.scale = Vector3(1.4, 0.8, 1.6)
	_bristles.position = Vector3(0, 0.4, -HALF_LENGTH + 0.4)
	add_child(_bristles)
	_refresh()


func seat(id: String) -> Vector3:
	var offset := FRONT_SEAT if id == painter else BACK_SEAT
	return global_position + Vector3(0, SEAT_HEIGHT, offset)


## Height of the track at (x, z), or NAN where there's nothing solid (a void or a blank shape).
func height_at(x: float, z: float) -> float:
	if absf(x) > track_half_width:
		return NAN
	var best := NAN
	for g in grounds:
		if z <= g["z0"] and z >= g["z1"]:
			best = g["y"] if is_nan(best) else maxf(best, g["y"])
	for s in shapes:
		var h: float = s.height_at(x, z)
		if not is_nan(h):
			best = h if is_nan(best) else maxf(best, h)
	return best


func supported(x: float, z: float) -> bool:
	return not is_nan(height_at(x, z - HALF_LENGTH)) and not is_nan(height_at(x, z + HALF_LENGTH))


## 0..1 while the final stroke is being held.
func stroke_progress() -> float:
	return clampf(_hold / STROKE_TIME, 0.0, 1.0)


func _physics_process(delta: float) -> void:
	if done:
		_seat_riders()
		return
	if final:
		var both := Input.is_action_pressed("p1_tool") and Input.is_action_pressed("p2_tool")
		_hold = _hold + delta if both else 0.0
		if _hold >= STROKE_TIME:
			_finish()
	else:
		_drive(delta)
	_seat_riders()


func _drive(delta: float) -> void:
	var forward := Input.get_action_strength(steerer + "_forward") - Input.get_action_strength(steerer + "_back")
	var side := Input.get_action_strength(steerer + "_right") - Input.get_action_strength(steerer + "_left")
	var p := global_position
	var nx := p.x + side * STRAFE_SPEED * delta
	var nz := p.z - forward * SPEED * delta
	blocker = ""
	if supported(nx, nz):
		p.x = nx
		p.z = nz
	elif supported(p.x, nz):
		p.z = nz
	elif supported(nx, p.z):
		p.x = nx
	if absf(nz - p.z) > 0.0001:
		for s in shapes:
			if not s.painted and s.spans_z(nz - HALF_LENGTH):
				blocker = s.name
	p.y = height_at(p.x, p.z)
	global_position = p
	if not swapped_seats and p.z <= swap_z:
		_swap()
	if p.z <= final_z:
		final = true
		_refresh()


func _swap() -> void:
	swapped_seats = true
	var old := steerer
	steerer = painter
	painter = old
	level.game_state.reach_checkpoint(1)
	_refresh()
	swapped.emit()


## The last stroke: every shape and floor comes back in color, and the chapter is done.
func _finish() -> void:
	done = true
	final = false
	for s in shapes:
		s.paint()
	_refresh()
	stroke_done.emit()
	level.game_state.complete()


func _seat_riders() -> void:
	if level == null:
		return
	for id in level.players:
		level.players[id].teleport(seat(id))


func _refresh() -> void:
	if _bristles != null:
		_bristles.material_override = Looks.toon("wren" if painter == "p1" else "ollie")
	for g in grounds:
		if g.has("mesh"):
			g["mesh"].material_override = Looks.toon("ch6.Wash Sage" if done else "blank")


func net_get() -> Dictionary:
	return {"steerer": steerer, "swapped": swapped_seats, "final": final, "done": done, "hold": _hold}


func net_set(d: Dictionary) -> void:
	steerer = d["steerer"]
	painter = "p2" if steerer == "p1" else "p1"
	swapped_seats = d["swapped"]
	final = d["final"]
	done = d["done"]
	_hold = d["hold"]
	_refresh()
