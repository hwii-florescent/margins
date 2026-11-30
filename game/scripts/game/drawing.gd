extends Node3D
## A drawing in the world (caterpillar, bird, cloud). Owns its DrawingState (single source of truth),
## its Motion, and a child AnimatableBody3D. Motion advances only while awake; collision is on only
## while the drawing is colored in. A disabled drawing ignores both tools and hides its cue
## (e.g. a rocket part before its ring, the boss nightlight before the beast is drowsy).
## Online: in group "net_sync"; net_get()/net_set() carry state, motion time and enabled.

signal state_changed

const DrawingState = preload("res://scripts/core/drawing_state.gd")
const Motion = preload("res://scripts/core/motion.gd")
const Looks = preload("res://scripts/render/looks.gd")

var state := DrawingState.new()
var motion: Motion
var body: AnimatableBody3D
var shape: CollisionShape3D
var parts: Array = []  ## [MeshInstance3D, palette key] pairs, restyled when the state changes
var marker_height := 1.6  ## how high its cue floats above aim_point()
var enabled := true:      ## false: tools ignore it and its cue hides
	set(value):
		enabled = value
		state_changed.emit()


func _init(motion_: Motion = null) -> void:
	motion = motion_ if motion_ != null else Motion.new()


func _ready() -> void:
	add_to_group("net_sync")
	body = AnimatableBody3D.new()
	body.sync_to_physics = true
	body.collision_layer = 1
	body.collision_mask = 0
	body.set_meta("drawing", self)
	add_child(body)
	shape = CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	body.add_child(shape)
	_build_visual()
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


func net_get() -> Dictionary:
	return {"s": state.state, "t": motion.time, "e": enabled}


func net_set(d: Dictionary) -> void:
	state.state = d["s"]
	motion.time = d["t"]
	enabled = d["e"]
	_update_pose()
	_apply_state()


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
	for part in parts:
		part[0].material_override = Looks.toon(part[1]) if state.is_solid() else Looks.outline_only()
	state_changed.emit()


## Adds a visual part under the body. Colored in: toon material of `key`; outline: Wren's dotted cue.
func add_part(mesh: Mesh, key: String, offset := Vector3.ZERO, scale_ := Vector3.ONE, rotation_ := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = offset
	mi.scale = scale_
	mi.rotation = rotation_
	body.add_child(mi)
	parts.append([mi, key])
	return mi


static func sphere(radius: float) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = radius
	m.height = radius * 2.0
	m.radial_segments = 24
	m.rings = 12
	return m


static func cylinder(top: float, bottom: float, height: float) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = top
	m.bottom_radius = bottom
	m.height = height
	m.radial_segments = 16
	return m


## Override: build visual parts with add_part().
func _build_visual() -> void:
	pass


## Override: place `body`, size `shape` and move parts from motion.progress().
func _update_pose() -> void:
	pass


## Override: per-physics-tick behavior that isn't movement (e.g. rain).
func _tick(_delta: float) -> void:
	pass
