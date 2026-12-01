extends Node3D
## A blue construction line in Chapter 5 (a flat platform-to-be).
## LINE (not solid) --pencil--> SKETCHED (solid for a few seconds, then back to LINE) --ink--> INKED
## (permanent). The Blank erases it (ERASED) until its room resets. The cue shows whose turn it is:
## the pencil holder's on a line, the ink holder's on a sketch (they trade at the swap).

enum Phase { LINE, SKETCHED, INKED, ERASED }

const Looks = preload("res://scripts/render/looks.gd")
const Cue = preload("res://scripts/chapters/ch4/cue.gd")
const DOTTED_SHADER := preload("res://shaders/dotted_outline.gdshader")

signal activated  ## inked for good

static var _line_look: Material

var size := Vector3.ONE
var phase := Phase.LINE
var time_left := 0.0
var pencil_who := "wren"  ## who holds the pencil (cue on a line)
var ink_who := "ollie"    ## who holds the ink (cue on a sketch)
var body: StaticBody3D
var cue: Node3D
var _shape: CollisionShape3D
var _mesh: MeshInstance3D


func _init(center := Vector3.ZERO, size_ := Vector3.ONE) -> void:
	position = center
	size = size_


func _ready() -> void:
	add_to_group("net_sync")
	body = StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.set_meta("drawing", self)  # so player.standing_on reports this line
	add_child(body)
	_shape = CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	_shape.shape = box
	body.add_child(_shape)
	_mesh = MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	_mesh.mesh = mesh
	body.add_child(_mesh)
	cue = Cue.new(Vector3(0, 1.0, 0))
	add_child(cue)
	_apply()


func sketch(seconds: float) -> bool:
	if phase != Phase.LINE:
		return false
	phase = Phase.SKETCHED
	time_left = seconds
	_apply()
	return true


func ink() -> bool:
	if phase != Phase.SKETCHED:
		return false
	phase = Phase.INKED
	time_left = 0.0
	_apply()
	activated.emit()
	return true


## A sketch fades back to a line (inked lines don't).
func fade() -> void:
	if phase == Phase.SKETCHED:
		phase = Phase.LINE
		time_left = 0.0
		_apply()


func erase() -> void:
	phase = Phase.ERASED
	time_left = 0.0
	_apply()


func reset() -> void:
	phase = Phase.LINE
	time_left = 0.0
	_apply()


func is_line() -> bool:
	return phase == Phase.LINE


func is_sketched() -> bool:
	return phase == Phase.SKETCHED


func is_inked() -> bool:
	return phase == Phase.INKED


func is_erased() -> bool:
	return phase == Phase.ERASED


func is_solid() -> bool:
	return phase == Phase.SKETCHED or phase == Phase.INKED


## The +Z end, the first part the Blank reaches.
func near_z() -> float:
	return global_position.z + size.z / 2.0


func aim_point() -> Vector3:
	return global_position


func set_holders(pencil: String, ink_: String) -> void:
	pencil_who = pencil
	ink_who = ink_
	_apply()


func _physics_process(delta: float) -> void:
	if phase == Phase.SKETCHED:
		time_left -= delta
		if time_left <= 0.0:
			fade()


func _apply() -> void:
	if body == null:
		return
	_shape.disabled = not is_solid()
	_mesh.visible = phase != Phase.ERASED
	match phase:
		Phase.LINE:
			_mesh.material_override = line_look()
			cue.show_for(pencil_who)
		Phase.SKETCHED:
			_mesh.material_override = Looks.toon("ch5.Graphite Mid")
			cue.show_for(ink_who)
		Phase.INKED:
			_mesh.material_override = Looks.toon("graphite")
			cue.show_for("")
		Phase.ERASED:
			cue.show_for("")


## A faint blue fill with a dashed blue outline: a non-photo-blue construction line.
static func line_look() -> Material:
	if _line_look == null:
		var fill: StandardMaterial3D = Looks.flat("ch5.Non-Photo Blue", 0.2).duplicate()
		var dashes := ShaderMaterial.new()
		dashes.shader = DOTTED_SHADER
		dashes.set_shader_parameter("line_color", Palette.color("ch5.Non-Photo Blue"))
		fill.next_pass = dashes
		_line_look = fill
	return _line_look


func net_get() -> Dictionary:
	return {"phase": phase, "time_left": time_left, "pencil": pencil_who, "ink": ink_who}


func net_set(d: Dictionary) -> void:
	phase = d.get("phase", phase)
	time_left = d.get("time_left", time_left)
	pencil_who = d.get("pencil", pencil_who)
	ink_who = d.get("ink", ink_who)
	_apply()
