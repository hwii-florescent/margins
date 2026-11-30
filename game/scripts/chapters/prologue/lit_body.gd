extends StaticBody3D
## A platform that is solid and visible only when switched on: by a lamp's light (hidden path)
## or once, for good (the bridge a switch lowers).

const Looks = preload("res://scripts/render/looks.gd")

var lamp: Node3D = null  ## when set, solid exactly while this lamp lights it
var solid := false
var _shape: CollisionShape3D


func _init(size: Vector3, look := "prologue.Old Wood") -> void:
	add_to_group("net_sync")
	_shape = CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	_shape.shape = box
	add_child(_shape)
	var mesh := BoxMesh.new()
	mesh.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = Looks.toon(look)
	add_child(mi)
	set_solid(false)


func set_solid(on: bool) -> void:
	solid = on
	collision_layer = 1 if on else 0
	_shape.disabled = not on
	visible = on


func _physics_process(_delta: float) -> void:
	if lamp != null:
		var lit: bool = lamp.lights(global_position)
		if lit != solid:
			set_solid(lit)


func net_get() -> Dictionary:
	return {"solid": solid}


func net_set(d: Dictionary) -> void:
	set_solid(d.get("solid", solid))
