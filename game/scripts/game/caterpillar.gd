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


const SEGMENTS := 13
const SEGMENT_SPACING := 0.8

var _segments: Array = []
var _head: Node3D


func _build_visual() -> void:
	for i in SEGMENTS:
		_segments.append(add_part(sphere(0.5), "ch1.Grass Crayon", Vector3.ZERO, Vector3(2.2, 1.0, 1.0)))
	_head = Node3D.new()
	body.add_child(_head)
	var head := add_part(sphere(0.55), "ch1.Grass Crayon")
	head.reparent(_head, false)
	for side in [-1.0, 1.0]:
		add_part(sphere(0.17), "paper", Vector3(side * 0.25, 0.25, -0.42)).reparent(_head, false)
		add_part(sphere(0.08), "graphite", Vector3(side * 0.25, 0.27, -0.56)).reparent(_head, false)
		add_part(cylinder(0.03, 0.03, 0.6), "graphite", Vector3(side * 0.2, 0.75, -0.1), Vector3.ONE, Vector3(0.3, 0, side * -0.4)).reparent(_head, false)
		add_part(sphere(0.09), "ch1.Sun Crayon", Vector3(side * 0.33, 1.05, -0.2)).reparent(_head, false)


func _update_pose() -> void:
	var l := length()
	body.position = tail + Vector3(0, HEIGHT / 2.0, -l / 2.0)
	(shape.shape as BoxShape3D).size = Vector3(WIDTH, HEIGHT, l)
	# Segments spread from the tail to just behind the head; spare segments hide inside the tail.
	var usable := maxf(l - 0.6, 0.0)
	for i in SEGMENTS:
		var along := minf(i * SEGMENT_SPACING, usable)
		_segments[i].position = Vector3(0, 0.05, l / 2.0 - 0.45 - along)
	_head.position = Vector3(0, 0.15, -l / 2.0 + 0.4)
