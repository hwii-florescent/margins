extends "res://scripts/game/tool.gd"
## Ollie's kazoo: wakes a colored drawing; toot again to freeze it.

signal tooted(drawing: Node)


func _is_valid(drawing: Node) -> bool:
	return not drawing.is_outline()


func _apply(drawing: Node) -> void:
	drawing.toot()
	tooted.emit(drawing)
