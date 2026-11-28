extends "res://scripts/game/drawing.gd"
## A crayon caterpillar that stretches across a gap toward −Z when awake.
## Length and collider follow motion progress: curled → full length (gap + overhang).

const WIDTH := 2.4
const HEIGHT := 0.6
const CURLED_LENGTH := 1.2

var tail := Vector3.ZERO  ## Where the caterpillar's tail rests (near edge of the gap).
var full_length := 9.5


func _init(tail_: Vector3 = Vector3.ZERO, full_length_: float = 9.5) -> void:
	super(Motion.new(1.6, 1.2, 1.6, 0.6))
	tail = tail_
	full_length = full_length_


func length() -> float:
	return lerpf(CURLED_LENGTH, full_length, motion.progress())


## Position of the head end (the −Z tip).
func head_z() -> float:
	return tail.z - length()


func aim_point() -> Vector3:
	return tail + Vector3(0, HEIGHT / 2.0, -CURLED_LENGTH / 2.0)


func _update_pose() -> void:
	var l := length()
	body.position = tail + Vector3(0, HEIGHT / 2.0, -l / 2.0)
	(shape.shape as BoxShape3D).size = Vector3(WIDTH, HEIGHT, l)
	(visual.mesh as BoxMesh).size = Vector3(WIDTH, HEIGHT, l)
