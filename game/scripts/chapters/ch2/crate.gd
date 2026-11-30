extends Node3D
## The lift's counterweight: a crate hanging on a rope. drop() lets it fall to `floor_y`; once landed its
## tape anchor (child "Anchor") switches on, so a zipline can start from it.

const Parts = preload("res://scripts/chapters/ch2/parts.gd")
const Anchor = preload("res://scripts/chapters/ch2/anchor.gd")

const SIZE := 0.8
const FALL_SPEED := 9.0
const ROPE := 4.0

var floor_y := 0.0
var state := "hanging"   ## hanging / falling / landed
var anchor: Node3D
var _rope: MeshInstance3D


func _init(hang: Vector3 = Vector3.ZERO, floor_y_ := 0.0) -> void:
	position = hang
	floor_y = floor_y_
	Parts.mesh(self, Parts.box(Vector3.ONE * SIZE), "ch2.Corrugate")
	_rope = Parts.mesh(self, Parts.cylinder(0.04, ROPE), "ch2.Marker Black", Vector3(0, SIZE / 2.0 + ROPE / 2.0, 0))
	anchor = Anchor.new()
	anchor.name = "Anchor"
	anchor.position = Vector3(0, SIZE / 2.0, 0)
	anchor.enabled = false
	add_child(anchor)


func _ready() -> void:
	add_to_group("net_sync")


func drop() -> void:
	if state == "hanging":
		state = "falling"
		_rope.visible = false


func _physics_process(delta: float) -> void:
	if state == "falling":
		position.y = move_toward(position.y, floor_y + SIZE / 2.0, FALL_SPEED * delta)
		if is_equal_approx(position.y, floor_y + SIZE / 2.0):
			state = "landed"
			anchor.enabled = true


func net_get() -> Dictionary:
	return {"state": state}


func net_set(d: Dictionary) -> void:
	state = d.get("state", state)
	_rope.visible = state == "hanging"
	anchor.enabled = state == "landed"
