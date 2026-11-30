extends AnimatableBody3D
## Counterweight lift: rests at `low`; once its counterweight rope is cut it rises to `high` and stays.

const Parts = preload("res://scripts/chapters/ch2/parts.gd")

const SPEED := 3.0
const SIZE := Vector3(3.0, 0.4, 3.0)

var low := Vector3.ZERO
var high := Vector3.ZERO
var rising := false


func _init(low_ := Vector3.ZERO, high_ := Vector3.UP) -> void:
	low = low_
	high = high_
	position = low
	sync_to_physics = true
	collision_layer = 1
	collision_mask = 0
	set_meta("drawing", self)
	Parts.add_box_shape(self, SIZE)
	Parts.mesh(self, Parts.box(SIZE), "ch2.Sticker Green")


func _ready() -> void:
	add_to_group("net_sync")


func rise() -> void:
	rising = true


func is_up() -> bool:
	return position.is_equal_approx(high)


func _physics_process(delta: float) -> void:
	if rising:
		position = position.move_toward(high, SPEED * delta)


func net_get() -> Dictionary:
	return {"rising": rising}


func net_set(d: Dictionary) -> void:
	rising = d.get("rising", rising)
