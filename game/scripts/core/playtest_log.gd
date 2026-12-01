extends Node
## Playtest log: what happened in one chapter or duel, saved as JSON to read after a playtest.
## attach() puts it under the level, so it only counts while the level runs: pause, menus and screens
## that stop the level (process_mode DISABLED) add no time. main.gd attaches it on the host or offline
## only (an online client's mirror never simulates).
##
## Per room (checkpoint to checkpoint): time and restarts (Restart from checkpoint in the pause menu), and per
## player respawns, falls (a respawn that isn't a both-downed one or a restart; a Blank catch or a
## rocket miss counts as a fall for both), downs, revives (times
## the partner stood them back up), pings and idle time (no movement input).
## File: `dir`/<timestamp>-<id>.json, saved at each checkpoint and restart, then once more when the
## play ends: completion, or the level going away (play again, quit, disconnect, closing the game).
## "ended" says which: "complete", "quit" (Quit in the pause menu), "closed" (window closed) or "left";
## "playing" for an interim save. Not pruned: each file is a few KB.

const MOVES := ["left", "right", "forward", "back"]
const PLAYER_STATS := ["respawns", "falls", "downs", "revives", "pings", "idle"]
const DEFAULT_DIR := "user://playtest"

## Test runs, the online check and the screenshot tour write elsewhere, so they never mix with real playtests.
static var dir := "user://test_playtest" if _automated() else DEFAULT_DIR

var level: Node
var path := ""  ## set on the first played tick; nothing is written for a level never played
var started := ""
var rooms: Array = []  ## one Dictionary per room, see _room()
var ended := ""
var time := 0.0
var _respawned: Array = []  ## this frame's respawns, [player_id, was_downed]; sorted at frame end
var _wiped := {}  ## player_id -> true: stood up by a both-downed respawn (not a revive)
var _ping_left := {}
var _restarted := false  ## this frame's respawns came from note_restart's restart


static func _automated() -> bool:
	var user := OS.get_cmdline_user_args()
	return OS.get_cmdline_args().has("res://tests/run_test_file.gd") or user.has("--net-check") or user.has("--screenshot-tour")


static func attach(level_: Node) -> Node:
	var node = new()
	node.name = "PlaytestLog"
	node.level = level_
	level_.add_child(node)
	return node


func _ready() -> void:
	var gs: Node = level.game_state
	rooms.append(_room(gs.checkpoint))
	gs.respawned.connect(_on_respawned)
	gs.checkpoint_reached.connect(func(index: int): rooms.append(_room(index)); save())
	gs.chapter_completed.connect(finish.bind("complete"))
	for id in level.players:
		level.players[id].downed_changed.connect(_on_downed.bind(id))


func _room(checkpoint: int) -> Dictionary:
	var room := {"checkpoint": checkpoint, "time": 0.0, "restarts": 0}
	for id in level.players:
		room[id] = {}
		for stat in PLAYER_STATS:
			room[id][stat] = 0.0 if stat == "idle" else 0
	return room


func _physics_process(delta: float) -> void:
	if ended != "":
		return
	if path == "":
		var now := Time.get_datetime_dict_from_system()
		started = Time.get_datetime_string_from_system()
		path = dir.path_join("%04d%02d%02d-%02d%02d%02d-%03d-%s.json" % [now.year, now.month, now.day,
			now.hour, now.minute, now.second, int(Time.get_unix_time_from_system() * 1000.0) % 1000, level.id])
	time += delta
	var room: Dictionary = rooms[-1]
	room.time += delta
	for id in level.players:
		if not MOVES.any(func(a): return Input.is_action_pressed(id + "_" + a)):
			room[id].idle += delta
		# ponytail: a ping is the marker's timer jumping up (player.gd has no ping signal); switch to
		# a signal if one is added.
		var marker: Node = level.players[id].ping_marker
		var left: float = marker.time_left if marker != null else 0.0
		if left > _ping_left.get(id, 0.0):
			room[id].pings += 1
		_ping_left[id] = left


func _on_respawned(player: Node) -> void:
	var id: String = player.player_id
	rooms[-1][id].respawns += 1
	if player.downed:
		_wiped[id] = true
	_respawned.append([id, player.downed])
	if _respawned.size() == 1:
		_sort_respawns.call_deferred()


## A respawn of a player still standing is a fall (off the page, into lava, caught by the Blank),
## unless it came from a pause-menu restart.
func _sort_respawns() -> void:
	for r in _respawned:
		if not r[1] and not _restarted:
			rooms[-1][r[0]].falls += 1
	_respawned.clear()
	_restarted = false


## main calls this right after Restart from checkpoint sent both players back.
func note_restart() -> void:
	rooms[-1].restarts += 1
	_restarted = true
	save()


func _on_downed(is_downed: bool, id: String) -> void:
	if is_downed:
		rooms[-1][id].downs += 1
	elif not _wiped.erase(id):
		rooms[-1][id].revives += 1


## Ends the log with `how` and saves it, once; later calls do nothing.
func finish(how: String) -> void:
	if ended != "" or path == "":
		return
	ended = how
	save()


func _exit_tree() -> void:
	finish("left")


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		finish("closed")


func to_dict() -> Dictionary:
	var totals := _room(-1)
	totals.erase("checkpoint")
	for room in rooms:
		totals.time += room.time
		totals.restarts += room.restarts
		for id in level.players:
			for stat in PLAYER_STATS:
				totals[id][stat] += room[id][stat]
	return {"chapter": level.id, "title": level.title, "started": started, "ended": ended if ended != "" else "playing",
		"completed": level.game_state.completed, "time": snappedf(time, 0.01),
		"rooms": rooms.map(_rounded), "totals": _rounded(totals)}


## A copy of a room with its times rounded to hundredths of a second.
func _rounded(room: Dictionary) -> Dictionary:
	var copy := room.duplicate(true)
	copy.time = snappedf(copy.time, 0.01)
	for id in level.players:
		copy[id].idle = snappedf(copy[id].idle, 0.01)
	return copy


## Writes the file now (an interim save while playing, or the final one).
func save() -> void:
	if path == "":
		return
	DirAccess.make_dir_recursive_absolute(dir)
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_warning("playtest log: can't write %s (%s)" % [path, error_string(FileAccess.get_open_error())])
		return
	file.store_string(JSON.stringify(to_dict(), "\t", false))
