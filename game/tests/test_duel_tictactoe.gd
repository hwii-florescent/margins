extends "res://tests/support/test_case.gd"
## Giant tic-tac-toe played with simulated controller input: walk onto tiles and press the tool in turn.

const Sim = preload("res://tests/support/sim.gd")
const Registry = preload("res://scripts/chapters/registry.gd")
const Scoreboard = preload("res://scripts/core/scoreboard.gd")
const SCRATCH := "user://test_scoreboard_tictactoe.json"

var sim
var board: Node3D


func _start() -> void:
	Scoreboard.path = SCRATCH
	if FileAccess.file_exists(SCRATCH):
		DirAccess.remove_absolute(SCRATCH)
	sim = Sim.new(self)
	sim.level = own(Registry.build("duel_tictactoe"))
	board = sim.level.get_node("Board")
	await sim.step(5)


func _end() -> void:
	if FileAccess.file_exists(SCRATCH):
		DirAccess.remove_absolute(SCRATCH)
	Scoreboard.path = Scoreboard.DEFAULT_PATH


## Walks `id` onto cell `i` (along Z first, then X), then presses the tool.
func _claim(id: String, i: int) -> bool:
	var at: Vector3 = board.to_global(board.cell_center(i))
	var p: CharacterBody3D = sim.player(id)
	var dz := func(_id): return absf(p.global_position.z - at.z) < 0.5
	var dx := func(_id): return absf(p.global_position.x - at.x) < 0.5
	if not dz.call(id):
		await sim.walk_until([id], "forward" if at.z < p.global_position.z else "back", dz)
	if not dx.call(id):
		await sim.walk_until([id], "left" if at.x < p.global_position.x else "right", dx)
	if board.cell_at(p.global_position) != i:
		return false
	var before: String = board.rules.cells[i]
	await sim.tap(id + "_tool")
	return before == "" and board.rules.cells[i] == id


func test_full_duel_with_inputs_only() -> void:
	await _start()
	assert_true(await _claim("p1", 0), "Wren takes a corner")
	assert_false(await _claim("p1", 3), "not Wren's turn")
	assert_true(await _claim("p2", 2), "Ollie answers")
	assert_true(await _claim("p1", 3), "Wren")
	assert_true(await _claim("p2", 5), "Ollie")
	assert_false(sim.level.game_state.completed)
	assert_true(await _claim("p1", 6), "Wren completes the left column")
	assert_true(sim.level.game_state.completed, "the duel ends on a line")
	assert_eq(sim.level.result_text, "WREN wins!\nWREN 1 vs. OLLIE 0")
	assert_false(await _claim("p2", 8), "no moves after the end")
	_end()


func test_draw_scores_nobody() -> void:
	await _start()
	for i in [0, 1, 2, 4, 3, 5, 7, 6]:
		board.rules.claim(i, board.rules.turn)  # setup: a nearly full board
	board.refresh()
	assert_true(await _claim("p1", 8), "Wren fills the last tile")
	assert_true(sim.level.game_state.completed)
	assert_eq(sim.level.result_text, "It's a draw!\nWREN 0 vs. OLLIE 0")
	_end()


func test_net_state_round_trips() -> void:
	await _start()
	board.net_set({"cells": ["p1", "", "", "", "p2", "", "", "", ""], "turn": "p1"})
	assert_eq(board.net_get()["cells"][4], "p2")
	assert_true(board.is_in_group("net_sync"))
	_end()
