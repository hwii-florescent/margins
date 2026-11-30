extends RefCounted
## Everything playable, in menu order. Each builder script has `static func build() -> Node3D`
## returning a level root (scripts/level/level.gd) with players "p1"/"p2" and a game_state.
## Registry.build sets the level's id and title, so builders don't repeat them.

const ENTRIES := [
	{"id": "prologue", "title": "Prologue · The Attic", "builder": "res://scripts/chapters/prologue/build.gd"},
	{"id": "ch1", "title": "Chapter 1 · Crayon Country", "builder": "res://scripts/level/level_builder.gd"},
	{"id": "ch2", "title": "Chapter 2 · The Cardboard Kingdom", "builder": "res://scripts/chapters/ch2/build.gd"},
	{"id": "ch3", "title": "Chapter 3 · The Panel Seas", "builder": "res://scripts/chapters/ch3/build.gd"},
	{"id": "ch4", "title": "Chapter 4 · Notebook Nights", "builder": "res://scripts/chapters/ch4/build.gd"},
	{"id": "ch5", "title": "Chapter 5 · The Unfinished", "builder": "res://scripts/chapters/ch5/build.gd"},
	{"id": "ch6", "title": "Chapter 6 · A New Page", "builder": "res://scripts/chapters/ch6/build.gd"},
	{"id": "duel_tictactoe", "title": "Doodle Duel · Giant Tic-Tac-Toe", "builder": "res://scripts/chapters/duels/tictactoe.gd"},
	{"id": "duel_hopscotch", "title": "Doodle Duel · Hopscotch Race", "builder": "res://scripts/chapters/duels/hopscotch.gd"},
]


static func ids() -> Array:
	return ENTRIES.map(func(e): return e["id"])


static func entry(id: String) -> Dictionary:
	for e in ENTRIES:
		if e["id"] == id:
			return e
	push_error("unknown chapter id: " + id)
	return {}


static func build(id: String) -> Node3D:
	var e := entry(id)
	var level: Node3D = load(e["builder"]).build()
	level.id = id
	level.title = e["title"]
	return level
