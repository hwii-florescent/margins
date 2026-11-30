extends "res://scripts/game/tool.gd"
## Ollie's Scissors (Chapter 2): cut along a blue dashed "cut here" line ●. With no line in reach,
## snip one of Wren's tape strips instead. `drawings` holds the level's cut lines.

signal snipped(target: Node)

var tape: Node = null   ## Wren's Tape Gun, set by the builder


func _init() -> void:
	display_name = "Scissors"


func hud_text() -> String:
	return "Scissors\nCut along ● lines"


func current_target(player: Node) -> Node:
	var line: Node = Targeting.pick(player.eye_position(), player.facing, candidates())
	if line != null or tape == null:
		return line
	var strips := []
	for s in tape.order:
		strips.append({"target": s, "position": s.aim_point(), "valid": true})
	return Targeting.pick(player.eye_position(), player.facing, strips)


func _is_valid(target: Node) -> bool:
	return target.has_method("cut") and not target.is_cut


func _apply(target: Node) -> void:
	if target.has_method("cut"):
		target.cut()
	else:
		tape.cut(target)
	snipped.emit(target)
