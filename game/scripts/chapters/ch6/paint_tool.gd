extends "res://scripts/game/tool.gd"
## Both players hold the giant paintbrush. Whoever sits in the painter's seat aims (aim assist) and
## shoots color at blank shapes; the steerer's tool does nothing until the final stroke, which the
## brush reads as a two-player hold.

const Looks = preload("res://scripts/render/looks.gd")

var brush: Node3D  ## set by the level builder


func _init() -> void:
	display_name = "Paintbrush"


func hud_text() -> String:
	var me: String = get_parent().player_id
	if brush.final:
		return "Paintbrush\nFinal stroke: BOTH hold RT  %d%%" % int(100.0 * brush.stroke_progress())
	return "Paintbrush\n" + ("Painting: aim + RT" if brush.painter == me else "Steering: move stick")


func current_target(player: Node) -> Node:
	if brush.final or brush.painter != player.player_id:
		return null
	return super(player)


func use(player: Node) -> Node:
	var target := current_target(player)
	if target != null:
		_apply(target)
	return target


func _is_valid(shape: Node) -> bool:
	return not shape.painted


func _apply(shape: Node) -> void:
	shape.paint()
	_splat(shape)


## A blob of the painter's color flies from the brush to the shape (visual only).
func _splat(shape: Node) -> void:
	var player: Node = get_parent()
	var blob := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 0.35
	ball.height = 0.7
	blob.mesh = ball
	blob.material_override = Looks.flat("wren" if player.player_id == "p1" else "ollie")
	brush.level.add_child(blob)
	blob.global_position = player.eye_position()
	var tween := blob.create_tween()
	tween.tween_property(blob, "global_position", shape.aim_point(), 0.35)
	tween.tween_callback(blob.queue_free)
