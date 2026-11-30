extends "res://scripts/game/tool.gd"
## Ollie's kazoo: wakes a colored drawing; toot again to freeze it.

signal tooted(drawing: Node)


func _init() -> void:
	display_name = "Kazoo"


func hud_text() -> String:
	return "Kazoo\nWake / freeze"


## Riding a moving drawing (the bird), Ollie's toot freezes the ride rather than something ahead.
func _prefer_ridden(drawing: Node) -> bool:
	return drawing.state.is_moving()


func _is_valid(drawing: Node) -> bool:
	return drawing.enabled and not drawing.is_outline()


func _apply(drawing: Node) -> void:
	drawing.toot()
	tooted.emit(drawing)
