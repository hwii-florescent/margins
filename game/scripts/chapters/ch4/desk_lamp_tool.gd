extends "res://scripts/game/tool.gd"
## Ollie's Desk Lamp (Chapter 4). Press to switch it on or off. The beam follows his facing as a
## tall fan of light; every prop it reaches (`drawings`, see shadow_caster.gd) casts a solid shadow
## on Wren's side of the page. A solid inked object with blocks_light between the lamp and a prop
## keeps that prop dark. Walking turns the beam with him, so he holds still while she uses it.

const Looks = preload("res://scripts/render/looks.gd")

const RANGE := 16.0
const HALF_ANGLE := deg_to_rad(40.0)
const BEAM_LENGTH := 7.0

var on := false
var blockers: Array = []  ## the level's ink blocks; solid ones with blocks_light stop the beam
var beam: MeshInstance3D


func _init() -> void:
	display_name = "Desk Lamp"


func _ready() -> void:
	beam = MeshInstance3D.new()
	beam.name = "LampBeam"
	var box := BoxMesh.new()
	box.size = Vector3(1.4, 1.0, BEAM_LENGTH)
	beam.mesh = box
	beam.material_override = Looks.flat("ch4.Lamp Glow", 0.3)
	beam.visible = false
	beam.add_to_group("net_sync")
	add_child(beam)


## Reads the beam, not `on`: the beam is what an online client receives.
func hud_text() -> String:
	return "Desk Lamp\n" + ("On · face the page" if beam != null and beam.visible else "Off")


func current_target(_player: Node) -> Node:
	return null


func use(_player: Node) -> Node:
	on = not on
	return null


func _physics_process(_delta: float) -> void:
	var player := get_parent()
	if player == null or not player.has_method("eye_position"):
		return
	shine(player.eye_position(), player.facing)


## Lights or darkens every prop for a lamp at `origin` aimed along `facing`. Returns the lit props.
func shine(origin: Vector3, facing: Vector3) -> Array:
	var d := Vector3(facing.x, 0.0, facing.z).normalized()
	var lit := []
	for caster in drawings:
		var hit: bool = on and reaches(origin, d, caster)
		caster.set_lit(hit, d)
		if hit:
			lit.append(caster)
	beam.visible = on
	if on and beam.is_inside_tree():
		beam.global_transform = Transform3D(Basis.looking_at(d), origin + d * (BEAM_LENGTH / 2.0 + 0.3))
	return lit


## Whether a beam from `origin` along `d` reaches any point of `caster` unblocked.
func reaches(origin: Vector3, d: Vector3, caster: Node) -> bool:
	if not caster.faces_page(d):
		return false
	for point in caster.sample_points():
		var flat := Vector3(point.x - origin.x, 0.0, point.z - origin.z)
		if flat.length() > RANGE or flat.length() < 0.01 or d.angle_to(flat) > HALF_ANGLE:
			continue
		if not _blocked(Vector3(origin.x, point.y, origin.z), point):
			return true
	return false


func _blocked(from: Vector3, to: Vector3) -> bool:
	for block in blockers:
		if block.blocks_light and block.solid and block.bounds().intersects_segment(from, to) != null:
			return true
	return false
