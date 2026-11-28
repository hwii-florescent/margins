extends Node
## Shared aim-assist logic for both tools. Subclasses decide which drawings are valid and what using does.

const Targeting = preload("res://scripts/core/targeting.gd")

var drawings: Array = []  ## Set by the level builder.


func candidates() -> Array:
	var list := []
	for drawing in drawings:
		list.append({"target": drawing, "position": drawing.aim_point(), "valid": _is_valid(drawing)})
	return list


func current_target(player: Node) -> Node:
	return Targeting.pick(player.eye_position(), player.facing, candidates(), player.standing_on)


## Uses the tool on the current target. Returns the target, or null when nothing is in reach.
func use(player: Node) -> Node:
	var target := current_target(player)
	if target != null:
		_apply(target)
	return target


func _is_valid(_drawing: Node) -> bool:
	return false


func _apply(_drawing: Node) -> void:
	pass
