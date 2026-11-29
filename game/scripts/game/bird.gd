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


func _build_visual() -> void:
	add_part(sphere(1.0), "ch1.Grape", Vector3(0, -0.05, 0.1), Vector3(1.15, 0.3, 1.25))
	add_part(sphere(0.45), "ch1.Grape", Vector3(0, 0.25, -1.3))
	add_part(cylinder(0.0, 0.16, 0.45), "ch1.Sun Crayon", Vector3(0, 0.2, -1.85), Vector3.ONE, Vector3(-PI / 2.0, 0, 0))
	for side in [-1.0, 1.0]:
		add_part(sphere(1.0), "ch1.Grape", Vector3(side * 1.45, 0.05, 0.2), Vector3(0.8, 0.12, 0.55), Vector3(0, 0, side * -0.25))
		add_part(sphere(0.12), "paper", Vector3(side * 0.22, 0.42, -1.62))
		add_part(sphere(0.06), "graphite", Vector3(side * 0.22, 0.44, -1.72))
	add_part(sphere(1.0), "ch1.Grape", Vector3(0, 0.05, 1.45), Vector3(0.5, 0.1, 0.45))


func _update_pose() -> void:
	body.position = low.lerp(high, motion.progress())
