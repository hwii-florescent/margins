extends "res://scripts/game/tool.gd"
## Wren's crayon: colors in a dotted outline. Owns the one CrayonRules instance (max 2 colored).

signal colored(drawing: Node, evicted: Node)

const CrayonRules = preload("res://scripts/core/crayon_rules.gd")

var rules := CrayonRules.new()


func _init() -> void:
	display_name = "Crayon"


func hud_text() -> String:
	return "Crayon\nDrawings %d / %d" % [rules.count(), CrayonRules.MAX_COLORED]


func _is_valid(drawing: Node) -> bool:
	return drawing.is_outline()


func _apply(drawing: Node) -> void:
	var evicted = rules.color(drawing)
	colored.emit(drawing, evicted)
