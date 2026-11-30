extends "res://scripts/game/drawing.gd"
## A crayon rain cloud. While awake it rains, and the flowers below grow. Frozen: no rain.

const SIZE := Vector3(3.0, 1.2, 2.0)
const GROW_SPEED := 0.6  ## meters per second

var flowers: Array = []
var _rain: CPUParticles3D


func _init(position_: Vector3 = Vector3.ZERO, flowers_: Array = []) -> void:
	super(Motion.new())
	position = position_
	flowers = flowers_
	marker_height = 2.2


func _ready() -> void:
	super()
	(shape.shape as BoxShape3D).size = SIZE
	_rain = CPUParticles3D.new()
	_rain.amount = 80
	_rain.lifetime = 0.9
	_rain.emitting = false
	_rain.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_rain.emission_box_extents = Vector3(1.6, 0.1, 3.5)
	_rain.direction = Vector3.DOWN
	_rain.gravity = Vector3(0, -14, 0)
	_rain.initial_velocity_min = 4.0
	_rain.initial_velocity_max = 5.0
	var drop := cylinder(0.03, 0.03, 0.35)
	drop.material = Looks.flat("ch1.Sky Crayon")
	_rain.mesh = drop
	_rain.position = Vector3(0, -0.8, 0)
	body.add_child(_rain)


func _build_visual() -> void:
	for p in [[0.0, 0.0, 0.0, 1.2], [1.3, -0.2, 0.3, 0.9], [-1.3, -0.2, -0.2, 0.95], [0.4, 0.5, -0.6, 0.85], [-0.5, 0.3, 0.8, 0.8]]:
		add_part(sphere(p[3]), "paper", Vector3(p[0], p[1], p[2]))


func _apply_state() -> void:
	super()
	if _rain != null:
		_rain.emitting = is_raining()


func is_raining() -> bool:
	return state.is_moving()


func _tick(delta: float) -> void:
	if is_raining():
		for flower in flowers:
			flower.grow(GROW_SPEED * delta)
