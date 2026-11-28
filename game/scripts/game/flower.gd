extends AnimatableBody3D
## A crayon flower that grows when rained on, up to its max height. Riders are carried up.

const WIDTH := 1.8
const MIN_HEIGHT := 0.1

var base := Vector3.ZERO
var max_height := 1.0
var height := MIN_HEIGHT
var _shape: CollisionShape3D
var _visual: MeshInstance3D


func _init(base_: Vector3 = Vector3.ZERO, max_height_: float = 1.0) -> void:
	base = base_
	max_height = max_height_


func _ready() -> void:
	sync_to_physics = true
	collision_layer = 1
	collision_mask = 0
	_shape = CollisionShape3D.new()
	_shape.shape = BoxShape3D.new()
	add_child(_shape)
	_visual = MeshInstance3D.new()
	_visual.mesh = BoxMesh.new()
	add_child(_visual)
	_apply()


func grow(amount: float) -> void:
	height = minf(height + amount, max_height)
	_apply()


func is_fully_grown() -> bool:
	return is_equal_approx(height, max_height)


func _apply() -> void:
	position = base + Vector3(0, height / 2.0, 0)
	(_shape.shape as BoxShape3D).size = Vector3(WIDTH, height, WIDTH)
	(_visual.mesh as BoxMesh).size = Vector3(WIDTH, height, WIDTH)
