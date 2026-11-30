extends RefCounted
## Running Doodle Duel score, WREN vs. OLLIE, kept between sessions in a small JSON file.
## Tests point `path` at a scratch file so they never touch the player's real scoreboard.

const DEFAULT_PATH := "user://scoreboard.json"

static var path := DEFAULT_PATH


static func wins() -> Dictionary:
	var scores := {"p1": 0, "p2": 0}
	if not FileAccess.file_exists(path):
		return scores
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) == OK and json.data is Dictionary:
		for id in scores:
			scores[id] = int(json.data.get(id, 0))
	return scores


static func add_win(player_id: String) -> Dictionary:
	var scores := wins()
	scores[player_id] = scores.get(player_id, 0) + 1
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		push_warning("scoreboard not saved: %s" % error_string(FileAccess.get_open_error()))
	else:
		f.store_string(JSON.stringify(scores))
	return scores


## "WREN 3 vs. OLLIE 2"
static func text(scores: Dictionary = wins()) -> String:
	return "WREN %d vs. OLLIE %d" % [scores["p1"], scores["p2"]]


## The results screen line for a finished duel: winner ("p1"/"p2") or "" for a draw.
## Records the win, then returns e.g. "WREN wins!\nWREN 3 vs. OLLIE 2".
static func finish(winner: String) -> String:
	if winner == "":
		return "It's a draw!\n" + text()
	return "%s wins!\n%s" % ["WREN" if winner == "p1" else "OLLIE", text(add_win(winner))]
