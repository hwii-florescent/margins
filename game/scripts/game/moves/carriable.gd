extends RigidBody3D
## Something a player picks up with grab, carries above the head, and throws with grab again.
## Group "carriable". Players walk through carriables (layer 3), so they're never a step stool.
## Fallen out of the world, it goes back to where it started.

const Looks = preload("res://scripts/render/looks.gd")
const LAYER := 4
const KILL_HEIGHT := -12.0

var carrier: Node3D = null
var size := Vector3(0.5, 0.5, 0.5)
var look := "paper"
var _home := Vector3.ZERO


func _init(size_ := Vector3(0.5, 0.5, 0.5), look_ := "paper") -> void:
	size = size_
	look = look_
	add_to_group("carriable")
	add_to_group("net_sync")
	collision_layer = LAYER
	collision_mask = 1 | LAYER
	mass = 2.0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	add_child(shape)
	var mesh := BoxMesh.new()
	mesh.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = Looks.toon(look)
	add_child(mi)


func _ready() -> void:
	_home = global_position


func pick_up(player: Node3D) -> void:
	carrier = player
	freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	freeze = true
	collision_layer = 0
	collision_mask = 0


func carry_to(point: Vector3) -> void:
	global_position = point
	rotation = Vector3.ZERO


func throw(velocity: Vector3) -> void:
	carrier = null
	freeze = false
	collision_layer = LAYER
	collision_mask = 1 | LAYER
	linear_velocity = velocity
	angular_velocity = Vector3.ZERO


func is_carried() -> bool:
	return carrier != null


func _physics_process(_delta: float) -> void:
	if carrier == null and global_position.y < KILL_HEIGHT:
		linear_velocity = Vector3.ZERO
		global_position = _home
