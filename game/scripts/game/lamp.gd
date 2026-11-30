extends "res://scripts/game/drawing.gd"
## A crayon lamp. Wren colors it in, Ollie wakes it and it shines (a light and a glowing bulb);
## frozen, it keeps shining. Erasers hide from a shining lamp; the Scribble Beast knocks lamps over.
## size scales the whole lamp (the boss nightlight is a big one).

const POST_HEIGHT := 2.2
const LIGHT_RANGE := 7.0

var base := Vector3.ZERO
var size := 1.0
var _light: OmniLight3D
var _halo: MeshInstance3D
var _bulb: MeshInstance3D


func _init(base_: Vector3 = Vector3.ZERO, size_ := 1.0) -> void:
	super(Motion.new())
	base = base_
	size = size_
	position = base_
	marker_height = 1.2 * size_


func _ready() -> void:
	super()
	body.position = Vector3(0, POST_HEIGHT * size / 2.0, 0)
	(shape.shape as BoxShape3D).size = Vector3(0.5, POST_HEIGHT, 0.5) * size
	_light = OmniLight3D.new()
	_light.light_color = Palette.color("ch1.Sun Crayon")
	_light.omni_range = LIGHT_RANGE * size
	_light.light_energy = 2.0
	_light.position = Vector3(0, POST_HEIGHT * size / 2.0 + 0.3 * size, 0)
	body.add_child(_light)
	_halo = MeshInstance3D.new()
	_halo.mesh = sphere(0.9 * size)
	_halo.material_override = Looks.flat("ch1.Sun Crayon", 0.3)
	_halo.position = _light.position
	body.add_child(_halo)
	_apply_state()


func _build_visual() -> void:
	var h := POST_HEIGHT * size
	add_part(cylinder(0.08 * size, 0.12 * size, h), "graphite")
	add_part(cylinder(0.35 * size, 0.45 * size, 0.15 * size), "graphite", Vector3(0, -h / 2.0 + 0.08 * size, 0))
	add_part(cylinder(0.2 * size, 0.55 * size, 0.45 * size), "ch1.Apple Red", Vector3(0, h / 2.0 + 0.45 * size, 0))
	_bulb = add_part(sphere(0.25 * size), "ch1.Sun Crayon", Vector3(0, h / 2.0 + 0.2 * size, 0))


func is_shining() -> bool:
	return state.state == DrawingState.State.AWAKE or state.state == DrawingState.State.FROZEN


func aim_point() -> Vector3:
	return global_position + Vector3(0, POST_HEIGHT * size * 0.75, 0)


func _apply_state() -> void:
	super()
	if _light == null:
		return
	var on := is_shining()
	_light.visible = on
	_halo.visible = on
	if on:
		_bulb.material_override = Looks.flat("ch1.Sun Crayon")
