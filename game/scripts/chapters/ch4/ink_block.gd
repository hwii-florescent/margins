extends Node3D
## Something drawn in orange ink, for Wren's Clicky Pen: solid (you can stand on it, it blocks you
## and, with blocks_light, stops Ollie's lamp) or see-through (a dashed orange outline you pass
## through, and light passes too). Orange ▲ cue: it's Wren's job.

const Looks = preload("res://scripts/render/looks.gd")
const Cue = preload("res://scripts/chapters/ch4/cue.gd")

signal activated  ## first clicked solid or see-through (once: toggling back and forth isn't a success)

var _clicked := false

var size := Vector3.ONE
var solid := true
var blocks_light := false
var body: StaticBody3D
var cue: Node3D
var _shape: CollisionShape3D
var _mesh: MeshInstance3D


func _init(center := Vector3.ZERO, size_ := Vector3.ONE, solid_ := true, blocks_light_ := false) -> void:
	position = center
	size = size_
	solid = solid_
	blocks_light = blocks_light_


func _ready() -> void:
	add_to_group("net_sync")
	body = StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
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
	cue = Cue.new(Vector3(0, size.y / 2.0 + 0.8, 0), "wren")
	add_child(cue)
	_apply()


func toggle() -> void:
	set_solid(not solid)


func set_solid(on: bool) -> void:
	if on == solid:
		return
	solid = on
	_apply()
	if not _clicked:
		_clicked = true
		activated.emit()


func bounds() -> AABB:
	return AABB(global_position - size / 2.0, size)


## Distance from `point` to the nearest point of this object (0 inside it).
func distance_to(point: Vector3) -> float:
	var b := bounds()
	return point.distance_to(point.clamp(b.position, b.end))


func aim_point() -> Vector3:
	return global_position


func _apply() -> void:
	if body == null:
		return
	_shape.disabled = not solid
	_mesh.material_override = Looks.toon("wren") if solid else Looks.outline_only()


func net_get() -> Dictionary:
	return {"solid": solid}


func net_set(d: Dictionary) -> void:
	set_solid(d.get("solid", solid))
