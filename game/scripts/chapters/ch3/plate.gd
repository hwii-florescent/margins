extends Area3D
## A floor button with Ollie's ● cue: the first player to step on it presses it for good.

signal pressed

const Parts = preload("res://scripts/chapters/ch2/parts.gd")

const SIZE := Vector3(2.0, 0.6, 2.0)

var is_pressed := false
var _cue: MeshInstance3D
var _top: MeshInstance3D


func _init() -> void:
	collision_layer = 0
	collision_mask = 2
	monitorable = false
	Parts.add_box_shape(self, SIZE)
	_top = Parts.mesh(self, Parts.box(Vector3(SIZE.x, 0.1, SIZE.z)), "ollie", Vector3(0, -SIZE.y / 2.0 + 0.05, 0))
	body_entered.connect(func(body): if body.has_method("teleport"): press.call_deferred())


func _ready() -> void:
	add_to_group("net_sync")
	_cue = Parts.cue(self, "ollie", 1.0)[0]


func press() -> void:
	if not is_pressed:
		is_pressed = true
		_top.position.y -= 0.05
		if _cue != null:
			_cue.visible = false
		pressed.emit()


func net_get() -> Dictionary:
	return {"pressed": is_pressed}


func net_set(d: Dictionary) -> void:
	if d.get("pressed", false):
		press()
