extends Node3D
## Cue over a blank shape: the current painter's sign (Wren ▲ orange, Ollie ● blue) bobbing above it,
## and a yellow ring when it's the painter's aim-assist target. Hidden once painted.

const Looks = preload("res://scripts/render/looks.gd")

var shape: Node3D
var brush: Node3D
var _triangle: MeshInstance3D
var _dot: MeshInstance3D
var _ring: MeshInstance3D
var _time := 0.0


func _init(shape_: Node3D = null, brush_: Node3D = null) -> void:
	shape = shape_
	brush = brush_


func _ready() -> void:
	var prism := PrismMesh.new()
	prism.size = Vector3(0.9, 0.8, 0.2)
	_triangle = _add(prism, "wren")
	var ball := SphereMesh.new()
	ball.radius = 0.38
	ball.height = 0.76
	_dot = _add(ball, "ollie")
	var torus := TorusMesh.new()
	torus.inner_radius = 1.4
	torus.outer_radius = 1.7
	_ring = _add(torus, "highlight")
	_ring.position.y = -1.6
	_ring.visible = false


func set_highlight(on: bool) -> void:
	_ring.visible = on and not shape.painted


func _process(delta: float) -> void:
	_time += delta
	global_position = shape.aim_point() + Vector3(0, 2.2 + sin(_time * 3.0) * 0.1, 0)
	_triangle.visible = not shape.painted and brush.painter == "p1"
	_dot.visible = not shape.painted and brush.painter == "p2"
	_triangle.rotation.y += delta * 1.5
	if shape.painted:
		_ring.visible = false


func _add(mesh: Mesh, key: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = Looks.flat(key)
	add_child(mi)
	return mi
