extends Node3D
## A ladder against a wall facing +Z (climb = forward, −Z). A player climbs only while the OTHER
## player holds it: standing at its base (or at its top, once up) holding grab. Alone, it wobbles.
## Position is the foot of the wall at the ladder's center.

const Looks = preload("res://scripts/render/looks.gd")
const WIDTH := 1.6
const DEPTH := 1.2        ## climbable volume in front of the wall
const HOLD_RANGE := 1.6
const HOLD_HEIGHT := 1.0

var height := 4.5
var held := false  ## someone is holding it (for the look and the net)
var _rails: Array[MeshInstance3D] = []
var _label: Label3D


func _init(height_ := 4.5) -> void:
	height = height_
	add_to_group("ladder")
	add_to_group("net_sync")


func _ready() -> void:
	for x in [-0.45, 0.45]:
		var rail := BoxMesh.new()
		rail.size = Vector3(0.1, height + 0.6, 0.1)
		_rails.append(_mesh(rail, Vector3(x, (height + 0.6) / 2.0, 0.25)))
	var rung_count := int(height / 0.5)
	for i in rung_count:
		var rung := BoxMesh.new()
		rung.size = Vector3(0.9, 0.07, 0.07)
		_rails.append(_mesh(rung, Vector3(0, 0.4 + i * 0.5, 0.25)))
	_label = Label3D.new()
	_label.text = "▲ hold ●"
	_label.font_size = 56
	_label.outline_size = 14
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.modulate = Palette.color("highlight")
	_label.outline_modulate = Palette.color("graphite")
	_label.position = Vector3(0, 2.2, 0.8)
	add_child(_label)
	_refresh()


func base_anchor() -> Vector3:
	return global_position + Vector3(0, 0, 0.6)


func top_anchor() -> Vector3:
	return global_position + Vector3(0, height, -1.2)


## Whether `player` is in the climbable volume.
func contains(player: Node3D) -> bool:
	var local := player.global_position - global_position
	return absf(local.x) <= WIDTH / 2.0 and local.z >= -0.05 and local.z <= DEPTH \
		and local.y >= -0.2 and local.y <= height + 0.5


## Whether someone other than `climber` is holding the ladder.
func is_held_for(climber: Node) -> bool:
	for p in get_tree().get_nodes_in_group("players"):
		if p != climber and _is_holding(p):
			return true
	return false


func _is_holding(p: Node3D) -> bool:
	if not p.grab_held() or p.climbing:
		return false
	for anchor in [base_anchor(), top_anchor()]:
		var to: Vector3 = p.global_position - anchor
		if Vector2(to.x, to.z).length() <= HOLD_RANGE and absf(to.y) <= HOLD_HEIGHT:
			return true
	return false


func _physics_process(_delta: float) -> void:
	var now := get_tree().get_nodes_in_group("players").any(_is_holding)
	if now != held:
		held = now
		_refresh()


func _refresh() -> void:
	for mi in _rails:
		mi.material_override = Looks.toon("highlight" if held else "graphite")
	if _label != null:
		_label.visible = not held


func _mesh(mesh: Mesh, offset: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = offset
	add_child(mi)
	return mi


func net_get() -> Dictionary:
	return {"held": held}


func net_set(d: Dictionary) -> void:
	held = d.get("held", held)
	_refresh()
