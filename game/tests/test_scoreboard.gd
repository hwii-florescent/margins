extends "res://tests/support/test_case.gd"
## The running WREN vs. OLLIE duel score is saved to and loaded from a JSON file (a scratch one here).

const Scoreboard = preload("res://scripts/core/scoreboard.gd")
const SCRATCH := "user://test_scoreboard.json"


func _use_scratch() -> void:
	Scoreboard.path = SCRATCH
	if FileAccess.file_exists(SCRATCH):
		DirAccess.remove_absolute(SCRATCH)


func test_starts_at_zero_and_saves_wins() -> void:
	_use_scratch()
	assert_eq(Scoreboard.wins(), {"p1": 0, "p2": 0})
	assert_eq(Scoreboard.text(), "WREN 0 vs. OLLIE 0")
	Scoreboard.add_win("p1")
	Scoreboard.add_win("p1")
	Scoreboard.add_win("p2")
	assert_true(FileAccess.file_exists(SCRATCH), "written to the overridden path")
	assert_eq(Scoreboard.wins(), {"p1": 2, "p2": 1}, "loaded back from disk")
	assert_eq(Scoreboard.text(), "WREN 2 vs. OLLIE 1")
	_finish()


func test_finish_lines() -> void:
	_use_scratch()
	assert_eq(Scoreboard.finish("p2"), "OLLIE wins!\nWREN 0 vs. OLLIE 1")
	assert_eq(Scoreboard.finish(""), "It's a draw!\nWREN 0 vs. OLLIE 1", "a draw scores nobody")
	assert_eq(Scoreboard.finish("p1"), "WREN wins!\nWREN 1 vs. OLLIE 1")
	_finish()


func test_corrupt_file_reads_as_zero() -> void:
	_use_scratch()
	var f := FileAccess.open(SCRATCH, FileAccess.WRITE)
	f.store_string("not json")
	f.close()
	assert_eq(Scoreboard.wins(), {"p1": 0, "p2": 0})
	_finish()


func _finish() -> void:
	DirAccess.remove_absolute(SCRATCH)
	Scoreboard.path = Scoreboard.DEFAULT_PATH
