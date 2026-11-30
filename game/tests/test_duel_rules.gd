extends "res://tests/support/test_case.gd"
## Doodle Duel rules as plain logic: tic-tac-toe lines, draws and turns; hopscotch order and skips.

const TicTacToe = preload("res://scripts/chapters/duels/tictactoe_rules.gd")
const Hopscotch = preload("res://scripts/chapters/duels/hopscotch_rules.gd")


func _play(moves: Array) -> TicTacToe:
	var r := TicTacToe.new()
	for i in moves.size():
		assert_true(r.claim(moves[i], "p1" if i % 2 == 0 else "p2"), "move %d on cell %d" % [i, moves[i]])
	return r


func test_every_line_wins() -> void:
	for line in TicTacToe.LINES:
		var others := [0, 1, 2, 3, 4, 5, 6, 7, 8].filter(func(c): return not line.has(c))
		# Wren takes the line; Ollie answers on two cells off it (two cells can't make a line).
		var r := TicTacToe.new()
		var ollie := others.slice(0, 2)
		r.claim(line[0], "p1")
		r.claim(ollie[0], "p2")
		r.claim(line[1], "p1")
		r.claim(ollie[1], "p2")
		assert_eq(r.result(), "", "no winner yet")
		r.claim(line[2], "p1")
		assert_eq(r.result(), "p1", "line %s" % [line])
	var o := _play([0, 3, 1, 4, 8, 5])
	assert_eq(o.result(), "p2", "Ollie wins a row")


func test_draw() -> void:
	# X O X / X O O / O X X
	var r := _play([0, 1, 2, 4, 3, 5, 7, 6, 8])
	assert_eq(r.result(), "draw")
	assert_true(r.is_over())


func test_turn_order_and_taken_cells() -> void:
	var r := TicTacToe.new()
	assert_false(r.claim(4, "p2"), "Wren goes first")
	assert_true(r.claim(4, "p1"))
	assert_false(r.claim(5, "p1"), "not twice in a row")
	assert_false(r.claim(4, "p2"), "taken")
	assert_false(r.claim(-1, "p2"), "off the board")
	assert_true(r.claim(5, "p2"))
	assert_eq(r.turn, "p1")


func test_no_moves_after_a_win() -> void:
	var r := _play([0, 3, 1, 4, 2])
	assert_eq(r.result(), "p1")
	assert_false(r.claim(5, "p2"), "game over")


func test_hopscotch_in_order_wins() -> void:
	var r := Hopscotch.new(4)
	assert_eq(r.land("p1", 1), "next")
	assert_eq(r.land("p1", 1), "", "standing still changes nothing")
	assert_eq(r.land("p1", 2), "next")
	assert_eq(r.land("p2", 1), "next", "courts are separate")
	assert_eq(r.land("p1", 3), "next")
	assert_eq(r.land("p1", 4), "finish")
	assert_eq(r.winner, "p1")
	assert_eq(r.land("p2", 2), "", "race is over")


func test_hopscotch_skip_sends_back() -> void:
	var r := Hopscotch.new(8)
	r.land("p2", 1)
	r.land("p2", 2)
	assert_eq(r.land("p2", 4), "skip")
	assert_eq(r.progress["p2"], 0)
	assert_eq(r.land("p2", 2), "skip", "must start again from 1")
	assert_eq(r.land("p2", 1), "next")
	assert_eq(r.land("p2", 1), "")
