extends "res://scripts/game/drawing.gd"
## A piece of the crayon rocket: a missing fin or nose (dotted outline until Wren colors it in), or
## the booster (already colored; Ollie wakes it to fire). The rocket moves it and enables it at the
## right moment. It never collides.

var kind := "fin"   ## "fin", "nose" or "booster"
var _flame: MeshInstance3D


func _init(kind_: String = "fin") -> void:
	super(Motion.new())
	kind = kind_
	marker_height = 1.0
	if kind == "booster":
		state.state = DrawingState.State.COLORED


func _ready() -> void:
	super()
	body.sync_to_physics = false  # it rides with the rocket (moved through its parent), never collides
	_flame = MeshInstance3D.new()
	_flame.mesh = cylinder(0.7, 0.05, 2.2)
	_flame.material_override = Looks.flat("ch1.Sun Crayon")
	_flame.rotation.x = -PI / 2.0
	_flame.position = Vector3(0, 0, 1.6)
	body.add_child(_flame)
	_apply_state()


func _build_visual() -> void:
	match kind:
		"nose":
			add_part(cylinder(0.0, 1.2, 1.8), "ch1.Apple Red", Vector3.ZERO, Vector3.ONE, Vector3(-PI / 2.0, 0, 0))
		"booster":
			add_part(cylinder(1.0, 0.8, 0.8), "graphite", Vector3.ZERO, Vector3.ONE, Vector3(PI / 2.0, 0, 0))
		_:
			var fin := BoxMesh.new()
			fin.size = Vector3(1.4, 0.15, 1.8)
			add_part(fin, "ch1.Sky Crayon")


## Awake booster: firing.
func is_firing() -> bool:
	return kind == "booster" and state.is_moving()


## Back to asleep (colored, not moving) after a ring.
func settle() -> void:
	state.state = DrawingState.State.COLORED
	_apply_state()


func _apply_state() -> void:
	super()
	shape.disabled = true
	if _flame != null:
		_flame.visible = is_firing()
