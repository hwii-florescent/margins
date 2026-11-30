extends RefCounted
## Hopscotch race rules: each player hops squares 1..count of their own court in order.
## Landing on the next square advances; landing past it (a skip) sends you back to the start.

var count := 8
var progress := {"p1": 0, "p2": 0}  ## highest square landed in order (0 = at the start)
var winner := ""


func _init(count_ := 8) -> void:
	count = count_


## A player landed on `square` (1..count). Returns "next", "skip", "finish" or "" (no change).
func land(who: String, square: int) -> String:
	if winner != "" or square <= progress[who]:
		return ""
	if square > progress[who] + 1:
		progress[who] = 0
		return "skip"
	progress[who] = square
	if square == count:
		winner = who
		return "finish"
	return "next"
