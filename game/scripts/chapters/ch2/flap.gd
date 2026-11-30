extends Node3D
## A cardboard flap on a hinge (this node, rotating about X; 0 = lying flat along -Z, +90° = standing up).
## Cut loose, it swings from closed_angle to open_angle. A strappable flap taped to a far anchor swings to
## strap_angle (level), and drops back to open_angle when the strap goes.

const Parts = preload("res://scripts/chapters/ch2/parts.gd")

const SWING_SPEED := 4.0   ## rad/s
const THICKNESS := 0.3

var length := 3.0
var width := 3.0
var closed_angle := 0.0
var open_angle := 0.0
var strap_angle := 0.0
var strappable := false
var state := "closed"   ## closed / open / strapped
var body: AnimatableBody3D


func _init(length_ := 3.0, width_ := 3.0, closed_ := 0.0, open_ := 0.0, strappable_ := false, strap_ := 0.0) -> void:
	length = length_
	width = width_
	closed_angle = closed_
	open_angle = open_
	strappable = strappable_
	strap_angle = strap_
	rotation.x = closed_angle
	body = AnimatableBody3D.new()
	body.name = "Body"
	body.sync_to_physics = false
	body.collision_layer = 1
	body.collision_mask = 0
	add_child(body)
	var offset := Vector3(0, -THICKNESS / 2.0, -length / 2.0)
	Parts.add_box_shape(body, Vector3(width, THICKNESS, length), offset)
	Parts.mesh(body, Parts.box(Vector3(width, THICKNESS, length)), "ch2.Kraft", offset)
	Parts.mesh(body, Parts.box(Vector3(width + 0.05, THICKNESS + 0.05, 0.15)), "ch2.Corrugate", Vector3(0, -THICKNESS / 2.0, -length + 0.075))


func _ready() -> void:
	add_to_group("net_sync")


## Cut loose along its "cut here" line.
func release() -> void:
	if state == "closed":
		state = "open"


func can_strap() -> bool:
	return strappable and state == "open"


func strap(on: bool) -> void:
	if on and state == "open":
		state = "strapped"
	elif not on and state == "strapped":
		state = "open"


func target_angle() -> float:
	match state:
		"open":
			return open_angle
		"strapped":
			return strap_angle
	return closed_angle


func is_settled() -> bool:
	return absf(rotation.x - target_angle()) < 0.01


func _physics_process(delta: float) -> void:
	rotation.x = move_toward(rotation.x, target_angle(), SWING_SPEED * delta)


func net_get() -> Dictionary:
	return {"state": state}


func net_set(d: Dictionary) -> void:
	state = d.get("state", state)
