extends AnimatableBody3D
## A crayon flower that grows when rained on, up to its max height. Riders are carried up.

const Looks = preload("res://scripts/render/looks.gd")
const WIDTH := 1.8
const MIN_HEIGHT := 0.1
const PETALS := ["ch1.Apple Red", "ch1.Sun Crayon", "ch1.Grape", "ch1.Sky Crayon"]

var base := Vector3.ZERO
var max_height := 1.0
var petal_key := "ch1.Apple Red"
var height := MIN_HEIGHT
var _shape: CollisionShape3D
var _stem: MeshInstance3D
var _bloom: MeshInstance3D


func _init(base_: Vector3 = Vector3.ZERO, max_height_: float = 1.0, index := 0) -> void:
	base = base_
	max_height = max_height_
	petal_key = PETALS[index % PETALS.size()]


func _ready() -> void:
	add_to_group("net_sync")
	sync_to_physics = true
	collision_layer = 1
	collision_mask = 0
	_shape = CollisionShape3D.new()
	_shape.shape = BoxShape3D.new()
	add_child(_shape)
	_stem = MeshInstance3D.new()
	var stem := CylinderMesh.new()
	stem.top_radius = 0.16
	stem.bottom_radius = 0.2
	_stem.mesh = stem
	_stem.material_override = Looks.toon("ch1.Grass Crayon")
	add_child(_stem)
	_bloom = MeshInstance3D.new()
	var bloom := CylinderMesh.new()
	bloom.top_radius = WIDTH / 2.0 + 0.05
	bloom.bottom_radius = WIDTH / 2.0 - 0.15
	bloom.height = 0.22
	bloom.radial_segments = 10
	_bloom.mesh = bloom
	_bloom.material_override = Looks.toon(petal_key)
	add_child(_bloom)
	_apply()


func grow(amount: float) -> void:
	height = minf(height + amount, max_height)
	_apply()


func net_get() -> Dictionary:
	return {"h": height}


func net_set(d: Dictionary) -> void:
	height = d["h"]
	_apply()


func is_fully_grown() -> bool:
	return is_equal_approx(height, max_height)


func _apply() -> void:
	position = base + Vector3(0, height / 2.0, 0)
	(_shape.shape as BoxShape3D).size = Vector3(WIDTH, height, WIDTH)
	(_stem.mesh as CylinderMesh).height = height
	_bloom.position = Vector3(0, height / 2.0 - 0.11, 0)
