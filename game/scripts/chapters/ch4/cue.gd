extends Node3D
## Floating cue for a Chapter 4/5 object, a child placed above it: orange ▲ when it's Wren's job,
## blue ● when it's Ollie's, nothing when `who` is "". set_highlight shows the yellow ring
## (a tool's reach or current target). The owner keeps `who` in its own net_get/net_set.

const Looks = preload("res://scripts/render/looks.gd")

var who := ""
var _triangle: MeshInstance3D
var _dot: MeshInstance3D
var _ring: MeshInstance3D
var _base := Vector3.ZERO
var _time := 0.0


func _init(offset := Vector3(0, 1.2, 0), who_ := "") -> void:
	_base = offset
	position = offset
	who = who_


func _ready() -> void:
	var prism := PrismMesh.new()
	prism.size = Vector3(0.55, 0.5, 0.12)
	_triangle = _mesh(prism, Looks.flat("wren"))
	var ball := SphereMesh.new()
	ball.radius = 0.22
	ball.height = 0.44
	_dot = _mesh(ball, Looks.flat("ollie"))
	var torus := TorusMesh.new()
	torus.inner_radius = 0.55
	torus.outer_radius = 0.7
	_ring = _mesh(torus, Looks.flat("highlight"))
	_ring.position.y = -0.45
	_ring.visible = false
	show_for(who)


func show_for(who_: String) -> void:
	who = who_
	if _triangle != null:
		_triangle.visible = who == "wren"
		_dot.visible = who == "ollie"


func set_highlight(on: bool) -> void:
	if _ring != null:
		_ring.visible = on


func is_highlighted() -> bool:
	return _ring != null and _ring.visible


func _process(delta: float) -> void:
	_time += delta
	position = _base + Vector3(0, sin(_time * 3.0) * 0.08, 0)
	_triangle.rotation.y += delta * 1.5
	_ring.rotation.y -= delta * 2.0


func _mesh(mesh: Mesh, material: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = material
	add_child(mi)
	return mi
