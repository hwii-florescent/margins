extends Camera3D
## Third-person camera for one player: follows from behind and above, always facing −Z (fixed yaw).
## Visual only, so it smooths in _process.

const OFFSET := Vector3(0, 3.6, 7.0)
const LOOK := Vector3(0, -2.4, -11.0)  ## look direction (fixed yaw)

var target: Node3D


func _ready() -> void:
	fov = 62.0
	snap()


func snap() -> void:
	if target == null:
		return
	global_position = target.global_position + OFFSET
	look_at(global_position + LOOK)


func _process(delta: float) -> void:
	if target == null:
		return
	global_position = global_position.lerp(target.global_position + OFFSET, 1.0 - exp(-6.0 * delta))
	look_at(global_position + LOOK)
