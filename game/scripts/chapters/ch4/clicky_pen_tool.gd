extends "res://scripts/game/tool.gd"
## Wren's Clicky Pen (Chapter 4): one click flips EVERY orange-inked object within REACH of her,
## on both sides of the page, between solid and see-through. One button that changes the level for
## both players: "Ready? ...Click!" `drawings` holds the level's ink blocks; the ones in reach show
## the yellow ring.

const REACH := 8.0

var clicks := 0


func _init() -> void:
	display_name = "Clicky Pen"


func hud_text() -> String:
	return "Clicky Pen\nClick: orange ink solid / see-through"


func in_reach(player: Node) -> Array:
	var point: Vector3 = player.global_position + Vector3(0, 0.75, 0)
	return drawings.filter(func(block): return block.distance_to(point) <= REACH)


func current_target(player: Node) -> Node:
	var reach := in_reach(player)
	return null if reach.is_empty() else reach[0]


func use(player: Node) -> Node:
	var reach := in_reach(player)
	for block in reach:
		block.toggle()
	clicks += 1
	return null if reach.is_empty() else reach[0]


func _process(_delta: float) -> void:
	var player := get_parent()
	if player == null or not player.has_method("eye_position"):
		return
	var reach := in_reach(player)
	for block in drawings:
		block.cue.set_highlight(reach.has(block))
