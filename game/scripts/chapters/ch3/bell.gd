extends Node3D
## A big comic bell (a switch) with Wren's ▲ cue. A POW! rings it once; listeners hear rang.

signal rang

const Parts = preload("res://scripts/chapters/ch2/parts.gd")

var rung := false
var _ring: MeshInstance3D
var _cue: MeshInstance3D
var _swing := 0.0


func _ready() -> void:
	add_to_group("net_sync")
	var cone := CylinderMesh.new()
	cone.top_radius = 0.2
	cone.bottom_radius = 0.6
	cone.height = 0.8
	Parts.mesh(self, cone, "ch3.Process Yellow")
	Parts.mesh(self, Parts.cylinder(0.08, 3.5), "ch3.Key Black", Vector3(0, -2.15, 0))
	var c := Parts.cue(self, "wren", 1.0)
	_cue = c[0]
	_ring = c[1]
	set_meta("marker", self)


func aim_point() -> Vector3:
	return global_position


func set_highlight(on: bool) -> void:
	_ring.visible = on


func powed(_direction: Vector3, _speed: float) -> void:
	if not rung:
		rung = true
		_swing = 1.0
		rang.emit()


func _process(delta: float) -> void:
	_cue.visible = not rung
	_swing = move_toward(_swing, 0.0, delta)
	rotation.z = sin(_swing * 20.0) * 0.3 * _swing


func net_get() -> Dictionary:
	return {"rung": rung}


func net_set(d: Dictionary) -> void:
	if d.get("rung", false):
		powed(Vector3.ZERO, 0.0)
