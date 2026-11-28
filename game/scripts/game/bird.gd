extends "res://scripts/game/drawing.gd"
## A crayon bird: a flying platform between a low and a high point. It starts its cycle with a
## pause at the bottom so riders can board, then rises, waits at the top, and comes back down.

const SIZE := Vector3(2.4, 0.4, 2.4)

var low := Vector3.ZERO
var high := Vector3.ZERO


func _init(low_: Vector3 = Vector3.ZERO, high_: Vector3 = Vector3.UP) -> void:
	super(Motion.new(3.0, 1.5, 3.0, 1.5))
	motion.start_resting()
	low = low_
	high = high_


func _ready() -> void:
	super()
	(shape.shape as BoxShape3D).size = SIZE
	(visual.mesh as BoxMesh).size = SIZE


func _update_pose() -> void:
	body.position = low.lerp(high, motion.progress())
