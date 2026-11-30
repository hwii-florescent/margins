extends "res://scripts/game/tool.gd"
## The Ink (Chapter 5; Ollie's first, Wren's after the swap): ink a sketch while it's still there and
## it becomes permanent. Ink is limited (`ink` left, shown in the HUD), so choose which steps to keep.

const Pencil = preload("res://scripts/chapters/ch5/pencil_tool.gd")

var ink := 2


func _init(ink_ := 2) -> void:
	display_name = "Ink"
	ink = ink_


func hud_text() -> String:
	return "Ink\nInk left %d" % ink


func _is_valid(line: Node) -> bool:
	return ink > 0 and line.is_sketched()


func _apply(line: Node) -> void:
	if ink > 0 and line.ink():
		ink -= 1


func _process(_delta: float) -> void:
	Pencil._highlight(self)
