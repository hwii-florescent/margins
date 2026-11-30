extends Node3D
## A prop on Ollie's side of the page (a pencil, a ruler) for his Desk Lamp. The prop itself is not
## solid. While the lamp lights it, its shadow is: a box on the far face of the page, the prop pushed
## along the beam onto the page plane and sticking out SHADOW_DEPTH. Aiming at an angle slides the
## shadow along the page. Blue ● cue (Ollie's job); the yellow ring shows while it's lit.

const Looks = preload("res://scripts/render/looks.gd")
const Cue = preload("res://scripts/chapters/ch4/cue.gd")

const SHADOW_DEPTH := 1.6
const MIN_AIM := 0.5  ## the beam must point at the page at least this much (|x| of its direction)

var size := Vector3.ONE
var page_x := 0.0     ## the page's center plane
var page_half := 0.1  ## half the page's thickness
var lit := false
var shift := 0.0      ## shadow offset along z from aiming at an angle
var shadow: StaticBody3D
var cue: Node3D
var _shadow_shape: CollisionShape3D


func _init(center := Vector3.ZERO, size_ := Vector3.ONE, page_x_ := 0.0, page_half_ := 0.1) -> void:
	position = center
	size = size_
	page_x = page_x_
	page_half = page_half_


func _ready() -> void:
	add_to_group("net_sync")
	var prop := MeshInstance3D.new()
	var prop_mesh := BoxMesh.new()
	prop_mesh.size = size
	prop.mesh = prop_mesh
	prop.material_override = Looks.toon("ch4.Ballpoint")
	add_child(prop)
	shadow = StaticBody3D.new()
	shadow.name = "Shadow"
	shadow.top_level = true
	shadow.collision_layer = 1
	shadow.collision_mask = 0
	add_child(shadow)
	_shadow_shape = CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(SHADOW_DEPTH, size.y, size.z)
	_shadow_shape.shape = box
	shadow.add_child(_shadow_shape)
	var shade := MeshInstance3D.new()
	var shade_mesh := BoxMesh.new()
	shade_mesh.size = box.size
	shade.mesh = shade_mesh
	shade.material_override = Looks.toon("ch4.Night Desk")
	shadow.add_child(shade)
	cue = Cue.new(Vector3(0, size.y / 2.0 + 0.7, 0), "ollie")
	add_child(cue)
	_apply()


## Whether a beam along `d` (flat, unit) travels from this prop toward the page.
func faces_page(d: Vector3) -> bool:
	return absf(d.x) >= MIN_AIM and (page_x - global_position.x) * d.x > 0.0


## Points the lamp tests for light: along the prop's length.
func sample_points() -> Array:
	var points := []
	for f in [-0.5, -0.25, 0.0, 0.25, 0.5]:
		points.append(global_position + Vector3(0, 0, size.z * f))
	return points


## Lit by a beam along `d` (flat, unit), or dark.
func set_lit(on: bool, d := Vector3(-1, 0, 0)) -> void:
	var s := 0.0
	if on and absf(d.x) > 0.001:
		s = (page_x - global_position.x) * d.z / d.x
	if on == lit and is_equal_approx(s, shift):
		return
	lit = on
	shift = s
	_apply()


## The shadow's center, on the face of the page away from the prop.
func shadow_center() -> Vector3:
	var side := -1.0 if global_position.x > page_x else 1.0
	return Vector3(page_x + side * (page_half + SHADOW_DEPTH / 2.0), global_position.y, global_position.z + shift)


func _apply() -> void:
	if shadow == null:
		return
	shadow.global_position = shadow_center()
	shadow.visible = lit
	_shadow_shape.disabled = not lit
	cue.set_highlight(lit)


func net_get() -> Dictionary:
	return {"lit": lit, "shift": shift}


func net_set(d: Dictionary) -> void:
	lit = d.get("lit", lit)
	shift = d.get("shift", shift)
	_apply()
