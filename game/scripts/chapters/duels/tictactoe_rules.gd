extends RefCounted
## Tic-tac-toe rules: 9 cells (index = row * 3 + col), Wren ("p1") moves first, turns alternate.

const LINES := [[0, 1, 2], [3, 4, 5], [6, 7, 8], [0, 3, 6], [1, 4, 7], [2, 5, 8], [0, 4, 8], [2, 4, 6]]

var cells := ["", "", "", "", "", "", "", "", ""]  ## "" free, else "p1" / "p2"
var turn := "p1"


## Claims cell `index` for `who` if it's their turn, the cell is free and the game is on.
func claim(index: int, who: String) -> bool:
	if who != turn or index < 0 or index > 8 or cells[index] != "" or is_over():
		return false
	cells[index] = who
	turn = "p2" if who == "p1" else "p1"
	return true


## "p1" / "p2" when someone has a line, "draw" when the board is full, else "".
func result() -> String:
	for line in LINES:
		var who: String = cells[line[0]]
		if who != "" and cells[line[1]] == who and cells[line[2]] == who:
			return who
	return "draw" if not cells.has("") else ""


func is_over() -> bool:
	return result() != ""
