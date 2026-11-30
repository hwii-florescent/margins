extends "res://scripts/game/tool.gd"
## Wren's crayon: colors in a dotted outline. Owns the one CrayonRules instance (max 2 colored).

signal colored(drawing: Node, evicted: Node)

const CrayonRules = preload("res://scripts/core/crayon_rules.gd")

var rules := CrayonRules.new()


func _init() -> void:
	display_name = "Crayon"


func hud_text() -> String:
	_prune()
	return "Crayon\nDrawings %d / %d" % [rules.count(), CrayonRules.MAX_COLORED]


func _is_valid(drawing: Node) -> bool:
	return drawing.enabled and drawing.is_outline()


func _apply(drawing: Node) -> void:
	_prune()
	var evicted = rules.color(drawing)
	colored.emit(drawing, evicted)


## Drawings that faded by other means (a beast knocked a lamp over) or were locked in for good
## (a rocket part after its ring) no longer use one of Wren's two crayon slots.
func _prune() -> void:
	rules.colored = rules.colored.filter(func(d): return is_instance_valid(d) and d.enabled and not d.is_outline())
