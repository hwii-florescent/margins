extends "res://scripts/game/drawing.gd"
## A crayon rain cloud. While awake it rains, and the flowers below grow. Frozen: no rain.

const SIZE := Vector3(3.0, 1.2, 2.0)
const GROW_SPEED := 0.6  ## meters per second

var flowers: Array = []


func _init(position_: Vector3 = Vector3.ZERO, flowers_: Array = []) -> void:
	super(Motion.new())
	position = position_
	flowers = flowers_


func _ready() -> void:
	super()
	(shape.shape as BoxShape3D).size = SIZE
	(visual.mesh as BoxMesh).size = SIZE


func is_raining() -> bool:
	return state.is_moving()


func _tick(delta: float) -> void:
	if is_raining():
		for flower in flowers:
			flower.grow(GROW_SPEED * delta)
