extends RefCounted
## Doodle Duel · Giant Tic-Tac-Toe: Wren vs. Ollie on a 3x3 board of floor tiles.
## Wren goes first; the result and the running scoreboard show on the results screen.

const LevelBuilder = preload("res://scripts/level/level_builder.gd")
const Board = preload("res://scripts/chapters/duels/tictactoe_board.gd")
const ClaimTool = preload("res://scripts/chapters/duels/claim_tool.gd")

const BOARD_CENTER := Vector3(0, 0, -8.0)


static func build() -> Node3D:
	var level := LevelBuilder.new_level()
	var geometry := Node3D.new()
	geometry.name = "Geometry"
	level.add_child(geometry)
	geometry.add_child(LevelBuilder.box_body(Vector3(0, -1.0, -6.0), Vector3(14.0, 2.0, 20.0)))
	var board: Node3D = Board.new()
	board.name = "Board"
	board.level = level
	board.position = BOARD_CENTER
	level.add_child(board)
	level.game_state.checkpoints.append(LevelBuilder.spawns(0.0, 2.0))
	var tools := {}
	for id in ["p1", "p2"]:
		tools[id] = ClaimTool.new()
		tools[id].board = board
	LevelBuilder.add_players(level, tools)
	return level
