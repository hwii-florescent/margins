extends "res://scripts/game/moves/carriable.gd"
## The attic flashlight. It shines only while someone carries it, and hands full means no jumping:
## so one player holds the light while the other jumps across the path it reveals.

const RADIUS := 12.0  ## horizontal reach of the light

var _light: OmniLight3D


func _init() -> void:
	super(Vector3(0.4, 0.5, 0.4), "prologue.Bulb Warm")
	var label := Label3D.new()
	label.text = "grab"
	label.font_size = 48
	label.outline_size = 12
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.modulate = Palette.color("highlight")
	label.outline_modulate = Palette.color("graphite")
	label.position.y = 0.7
	label.name = "Hint"
	add_child(label)
	_light = OmniLight3D.new()
	_light.light_color = Palette.color("prologue.Bulb Warm")
	_light.omni_range = RADIUS
	_light.light_energy = 2.0
	_light.visible = false
	add_child(_light)


func is_lit() -> bool:
	return carrier != null


## Whether `point` is inside the light right now.
func lights(point: Vector3) -> bool:
	var to := point - global_position
	return is_lit() and Vector2(to.x, to.z).length() <= RADIUS


func _physics_process(delta: float) -> void:
	super(delta)
	_light.visible = is_lit()
	get_node("Hint").visible = not is_lit()


func net_get() -> Dictionary:
	return {"lit": is_lit()}


func net_set(d: Dictionary) -> void:
	_light.visible = d.get("lit", false)
	get_node("Hint").visible = not _light.visible
