extends Node3D
## A drawing in the world (caterpillar, bird, cloud). Owns its DrawingState (single source of truth),
## its Motion, and a child AnimatableBody3D. Motion advances only while awake; collision is on only
## while the drawing is colored in.

signal state_changed

const DrawingState = preload("res://scripts/core/drawing_state.gd")
const Motion = preload("res://scripts/core/motion.gd")

var state := DrawingState.new()
var motion: Motion
var body: AnimatableBody3D
var shape: CollisionShape3D
var visual: MeshInstance3D


func _init(motion_: Motion = null) -> void:
	motion = motion_ if motion_ != null else Motion.new()


func _ready() -> void:
	body = AnimatableBody3D.new()
	body.sync_to_physics = true
	body.collision_layer = 1
	body.collision_mask = 0
	body.set_meta("drawing", self)
	add_child(body)
	shape = CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	body.add_child(shape)
	visual = MeshInstance3D.new()
	visual.mesh = BoxMesh.new()
	body.add_child(visual)
	_update_pose()
	_apply_state()


## Wren's crayon (called through CrayonRules).
func color() -> bool:
	var changed := state.color()
	if changed:
		_apply_state()
	return changed


## Ollie's kazoo.
func toot() -> bool:
	var changed := state.toot()
	if changed:
		_apply_state()
	return changed


## Back to a dotted outline: turn collision off FIRST, then reset the motion, so a teleporting
## body never pushes a rider.
func fade() -> void:
	shape.disabled = true
	state.fade()
	motion.reset()
	_update_pose()
	_apply_state()


func is_outline() -> bool:
	return state.state == DrawingState.State.OUTLINE


## Where tools aim at this drawing.
func aim_point() -> Vector3:
	return body.global_position


func _physics_process(delta: float) -> void:
	if state.is_moving():
		motion.advance(delta)
		_update_pose()
	_tick(delta)


func _apply_state() -> void:
	shape.disabled = not state.is_solid()
	state_changed.emit()


## Override: place `body` and size `shape` / `visual` from motion.progress().
func _update_pose() -> void:
	pass


## Override: per-physics-tick behavior that isn't movement (e.g. rain).
func _tick(_delta: float) -> void:
	pass
