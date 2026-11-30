extends Node3D
## Floating cue above a drawing (docs/03-art-direction.md "Readability rules"):
## outline → orange ▲ (Wren's job); asleep → blue ● + "Zzz" (Ollie's job);
## frozen → blue ● + "||" (Ollie can wake it); awake → nothing. A yellow ring marks a tool's current target.

const Looks = preload("res://scripts/render/looks.gd")

var drawing: Node3D
var height := 1.6
var _triangle: MeshInstance3D
var _dot: MeshInstance3D
var _label: Label3D
var _ring: MeshInstance3D
var _time := 0.0


func _init(drawing_: Node3D = null, height_ := 1.6) -> void:
	drawing = drawing_
	height = height_


func _ready() -> void:
	_triangle = _mesh(_prism(), Looks.flat("wren"))
	_dot = _mesh(_ball(0.22), Looks.flat("ollie"))
	_label = Label3D.new()
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.font_size = 72
	_label.outline_size = 18
	_label.modulate = Palette.color("ollie")
	_label.outline_modulate = Palette.color("paper")
	_label.position = Vector3(0.55, 0.35, 0)
	_label.no_depth_test = true
	add_child(_label)
	_ring = _mesh(_torus(), Looks.flat("highlight"))
	_ring.position.y = -height + 0.5
	drawing.state_changed.connect(refresh)
	refresh()


## Which cue is showing: "wren", "sleeping", "frozen" or "none".
func cue() -> String:
	if _triangle.visible:
		return "wren"
	if _dot.visible:
		return "sleeping" if _label.text == "Zzz" else "frozen"
	return "none"


func refresh() -> void:
	var s: int = drawing.state.state
	var State = drawing.DrawingState.State
	_triangle.visible = drawing.enabled and s == State.OUTLINE
	_dot.visible = drawing.enabled and (s == State.COLORED or s == State.FROZEN)
	_label.visible = _dot.visible
	_label.text = "Zzz" if s == State.COLORED else "||"


func set_highlight(on: bool) -> void:
	_ring.visible = on


func _process(delta: float) -> void:
	_time += delta
	global_position = drawing.aim_point() + Vector3(0, height + sin(_time * 3.0) * 0.08, 0)
	_triangle.rotation.y += delta * 1.5
	_ring.rotation.y -= delta * 2.0


func _mesh(mesh: Mesh, material: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = material
	add_child(mi)
	return mi


static func _prism() -> PrismMesh:
	var m := PrismMesh.new()
	m.size = Vector3(0.55, 0.5, 0.12)
	return m


static func _ball(r: float) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	return m


static func _torus() -> TorusMesh:
	var m := TorusMesh.new()
	m.inner_radius = 0.9
	m.outer_radius = 1.1
	return m
