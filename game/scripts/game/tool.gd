extends Node
## Shared aim-assist logic for both tools. Subclasses decide which drawings are valid and what using does.

const Targeting = preload("res://scripts/core/targeting.gd")

var drawings: Array = []  ## Set by the level builder.
var display_name := ""    ## Shown in the HUD and on the join screen.


## The player's HUD line under their name (first line is the tool's name).
func hud_text() -> String:
	return display_name


func candidates() -> Array:
	var list := []
	for drawing in drawings:
		list.append({"target": drawing, "position": drawing.aim_point(), "valid": _is_valid(drawing)})
	return list


func current_target(player: Node) -> Node:
	var ridden: Node = player.standing_on
	if ridden != null and _prefer_ridden(ridden) and _is_valid(ridden):
		return ridden
	return Targeting.pick(player.eye_position(), player.facing, candidates(), ridden)


## Uses the tool on the current target. Returns the target, or null when nothing is in reach.
func use(player: Node) -> Node:
	var target := current_target(player)
	if target != null:
		_apply(target)
	return target


## Whether the drawing under the player's feet beats anything in front (e.g. a moving ride).
func _prefer_ridden(_drawing: Node) -> bool:
	return false


func _is_valid(_drawing: Node) -> bool:
	return false


func _apply(_drawing: Node) -> void:
	pass
