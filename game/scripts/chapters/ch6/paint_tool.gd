extends "res://scripts/game/tool.gd"
## Both players hold the giant paintbrush. Whoever sits in the painter's seat aims (aim assist) and
## shoots color at blank shapes; the steerer's tool does nothing until the final stroke, which the
## brush reads as a two-player hold.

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
