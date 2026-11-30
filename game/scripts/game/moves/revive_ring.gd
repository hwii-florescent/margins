extends Node3D
## Progress ring over a downed player: segments fill in highlight while the partner holds grab nearby.

const Looks = preload("res://scripts/render/looks.gd")
const SEGMENTS := 12
const RADIUS := 0.45

var _segments: Array[MeshInstance3D] = []
var progress := -1.0  ## 0..1 while downed, -1 = hidden


func _ready() -> void:
	for i in SEGMENTS:
		var mi := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.2, 0.08, 0.06)
		mi.mesh = box
		var a := TAU * i / SEGMENTS
		mi.position = Vector3(sin(a), cos(a), 0) * RADIUS  # upright ring, facing the cameras (+Z)
		mi.rotation.z = -a
		add_child(mi)
		_segments.append(mi)
	set_progress(progress)


## Segments lit = progress; a negative value hides the ring.
func set_progress(value: float) -> void:
	progress = value
	visible = value >= 0.0
	var lit := ceili(clampf(value, 0.0, 1.0) * SEGMENTS)
	for i in _segments.size():
		_segments[i].material_override = Looks.flat("highlight" if i < lit else "graphite")


func lit_segments() -> int:
	return ceili(clampf(progress, 0.0, 1.0) * SEGMENTS) if visible else 0
