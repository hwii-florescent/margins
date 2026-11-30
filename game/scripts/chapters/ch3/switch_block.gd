extends StaticBody3D
## A comic-panel block that a switch turns solid or away (a gate opening, a gutter bridge appearing).

const Parts = preload("res://scripts/chapters/ch2/parts.gd")

var solid := true
var _shape: CollisionShape3D


func _init(size: Vector3 = Vector3.ONE, key := "ch3.Newsprint", solid_ := true) -> void:
	collision_layer = 1
	_shape = Parts.add_box_shape(self, size)
	Parts.mesh(self, Parts.box(size), key)
	set_solid(solid_)


func _ready() -> void:
	add_to_group("net_sync")


func set_solid(on: bool) -> void:
	solid = on
	visible = on
	_shape.disabled = not on


func toggle() -> void:
	set_solid(not solid)


func net_get() -> Dictionary:
	return {"solid": solid}


func net_set(d: Dictionary) -> void:
	set_solid(d.get("solid", solid))
