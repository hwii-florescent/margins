extends "res://scripts/game/tool.gd"
## Tic-tac-toe chalk: press the tool on your turn while standing on a free tile to claim it.

var board: Node3D  ## set by the duel builder


func _init() -> void:
	display_name = "Chalk"


func hud_text() -> String:
	if board.rules.is_over():
		return "Chalk"
	return "Chalk\n" + ("Your turn: stand on a tile + RT" if board.rules.turn == get_parent().player_id else "Wait for your turn")


func current_target(_player: Node) -> Node:
	return null


func use(player: Node) -> Node:
	return board if board.try_claim(player) else null
