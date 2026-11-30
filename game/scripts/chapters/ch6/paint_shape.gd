extends Node3D
## A blank shape in the white world (bridge, hill, cloud). The painter colors it in, and only then
## is it something the brush can ride over. A ramp shape rises from y0 at its near end to y1 at its far end.

signal state_changed

const Looks = preload("res://scripts/render/looks.gd")
const THICKNESS := 0.6

var z0 := 0.0       ## near end (larger z; progress runs along -Z)
var z1 := -8.0      ## far end
var x := 0.0        ## lane center
var width := 4.0
var y0 := 0.0       ## track height at z0
var y1 := 0.0       ## track height at z1
var color_key := "ch6.Wash Rose"
var painted := false
var marker: Node3D  ## the painter's ▲/● cue plus a target ring (set_highlight), built by the level
var _mesh: MeshInstance3D
var _shape: CollisionShape3D


func _init(data: Dictionary = {}) -> void:
	for key in data:
		set(key, data[key])
	add_to_group("net_sync")


func _ready() -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	add_child(body)
	var length := z0 - z1
	var rise := y1 - y0
	var box := BoxMesh.new()
	box.size = Vector3(width, THICKNESS, sqrt(length * length + rise * rise))
	_mesh = MeshInstance3D.new()
	_mesh.mesh = box
	body.add_child(_mesh)
	_shape = CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = box.size
	_shape.shape = shape
	body.add_child(_shape)
	body.position = Vector3(x, (y0 + y1) / 2.0 - THICKNESS / 2.0, (z0 + z1) / 2.0)
	body.rotation.x = atan2(rise, length)
	_refresh()


## Track height at (px, pz) when the shape is painted and under that point, else NAN.
func height_at(px: float, pz: float) -> float:
	if not painted or absf(px - x) > width / 2.0 or pz > z0 or pz < z1:
		return NAN
	return lerpf(y0, y1, (z0 - pz) / (z0 - z1))


func spans_z(pz: float) -> bool:
	return pz <= z0 and pz >= z1


func aim_point() -> Vector3:
	return Vector3(x, (y0 + y1) / 2.0, (z0 + z1) / 2.0)


func paint() -> bool:
	if painted:
		return false
	painted = true
	_refresh()
	return true


func net_get() -> Dictionary:
	return {"painted": painted}


func net_set(d: Dictionary) -> void:
	if d.get("painted", painted) != painted:
		painted = d["painted"]
		_refresh()


func _refresh() -> void:
	if _mesh == null:
		return
	_mesh.material_override = Looks.toon(color_key) if painted else Looks.flat("blankShadow", 0.45)
	_shape.disabled = not painted
	state_changed.emit()
