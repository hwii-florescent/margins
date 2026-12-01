extends "res://tests/support/test_case.gd"
## Playtest log: counts per room while the level runs (not while paused), and writes
## <dir>/<timestamp>-<id>.json at checkpoints, restarts, completion and teardown (once); read back here.
## (JSON numbers read back as floats.)

const Sim = preload("res://tests/support/sim.gd")
const LevelBuilder = preload("res://scripts/level/level_builder.gd")
const PlaytestLog = preload("res://scripts/core/playtest_log.gd")
const Player = preload("res://scripts/game/player.gd")
const MAIN := preload("res://scenes/main.tscn")
const SCRATCH := "user://test_playtest"


func _clean() -> void:
	PlaytestLog.dir = SCRATCH
	DirAccess.make_dir_recursive_absolute(SCRATCH)
	for f in DirAccess.get_files_at(SCRATCH):
		DirAccess.remove_absolute(SCRATCH.path_join(f))


func _files() -> PackedStringArray:
	return DirAccess.get_files_at(SCRATCH)


func _read(path: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(path))


## Flat 20 × 60 m floor; checkpoint 0 at z = 2, checkpoint 1 at z = −20. Hands only.
func _arena() -> Node3D:
	var level := LevelBuilder.new_level()
	level.id = "arena"
	level.title = "Arena"
	level.add_child(LevelBuilder.box_body(Vector3(0, -1, -20), Vector3(20, 2, 60)))
	level.game_state.checkpoints.append(LevelBuilder.spawns(0.0, 2.0))
	level.game_state.checkpoints.append(LevelBuilder.spawns(0.0, -20.0))
	LevelBuilder.add_players(level, {})
	return level


func test_counts_rooms_and_is_read_back_on_completion() -> void:
	_clean()
	var sim := Sim.new(self)
	var level := _arena()
	var log: Node = PlaytestLog.attach(level)
	sim.level = own(level)
	await sim.step(10)
	assert_eq(_files().size(), 0, "nothing saved yet")
	# Room 0: Wren walks for 30 ticks, Ollie never moves.
	Input.action_press("p1_forward")
	await sim.step(30)
	Input.action_release("p1_forward")
	await sim.tap("p1_ping")
	await sim.tap("p1_ping")
	await sim.tap("p2_ping")
	sim.player("p2").teleport(Vector3(0.6, -20, 2.0))  # off the page: a fall
	await sim.step(3)
	sim.player("p1").knock_down()
	sim.player("p2").teleport(sim.player("p1").global_position + Vector3(0.8, 0, 0))
	await sim.step(3)
	Input.action_press("p2_grab")
	assert_true(await sim.wait_until(func(): return not sim.player("p1").downed, 200), "revived")
	Input.action_release("p2_grab")
	var room0_time: float = log.rooms[0].time
	level.game_state.reach_checkpoint(1)
	assert_eq(_files().size(), 1, "saved at the checkpoint")
	assert_eq(_read(SCRATCH.path_join(_files()[0])).ended, "playing")
	# Room 1: both go down (a wipe, not falls or revives), then a restart sends both back.
	await sim.step(5)
	sim.player("p1").knock_down()
	sim.player("p2").knock_down()
	await sim.step(5)
	for id in ["p1", "p2"]:
		level.game_state.respawn(sim.player(id))
	log.note_restart()  # as main's Restart from checkpoint does
	await sim.step(5)
	assert_eq(_read(SCRATCH.path_join(_files()[0])).rooms[1].restarts, 1.0, "saved at the restart")
	# Paused: nothing counts.
	var t: float = log.time
	var idle: float = log.rooms[1].p2.idle
	level.process_mode = Node.PROCESS_MODE_DISABLED
	await sim.step(30)
	assert_eq(log.time, t, "no time while paused")
	assert_eq(log.rooms[1].p2.idle, idle, "no idle time while paused")
	level.process_mode = Node.PROCESS_MODE_INHERIT
	await sim.step(10)
	level.game_state.complete()
	var files := _files()
	assert_eq(files.size(), 1, "one file per play")
	assert_true(files[0].ends_with("-arena.json") and files[0].length() > 20, files[0])
	var d := _read(SCRATCH.path_join(files[0]))
	assert_eq(d.chapter, "arena")
	assert_eq(d.ended, "complete")
	assert_true(d.completed)
	assert_eq(d.rooms.size(), 2)
	var r0: Dictionary = d.rooms[0]
	var r1: Dictionary = d.rooms[1]
	assert_near(r0.time, room0_time, 0.006, "room 0 time")
	assert_near(r0.p2.idle, r0.time, 0.011, "Ollie idle all room")
	assert_near(r0.p1.idle, r0.time - 0.5, 0.05, "Wren moved for half a second")
	assert_eq([r0.p1.pings, r0.p2.pings], [2.0, 1.0], "pings")
	assert_eq([r0.p1.respawns, r0.p1.falls, r0.p2.respawns, r0.p2.falls], [0.0, 0.0, 1.0, 1.0], "Ollie fell once")
	assert_eq([r0.p1.downs, r0.p1.revives, r0.p2.downs, r0.p2.revives], [1.0, 1.0, 0.0, 0.0], "Wren down and revived")
	assert_eq(r0.restarts, 0)
	assert_eq(r1.checkpoint, 1)
	for id in ["p1", "p2"]:
		assert_eq([r1[id].downs, r1[id].revives, r1[id].respawns, r1[id].falls], [1.0, 0.0, 2.0, 0.0], id + ": wipe + restart")
	assert_eq(r1.restarts, 1)
	assert_near(r1.time, 25.0 / 60.0, 0.03, "paused frames not counted (%.3f)" % r1.time)
	assert_near(d.time, r0.time + r1.time, 0.02, "total time")
	assert_eq(d.totals.p1.downs, 2)
	assert_eq(d.totals.restarts, 1)
	# Tearing the level down afterwards doesn't write it again.
	var text := FileAccess.get_file_as_string(SCRATCH.path_join(files[0]))
	level.free()
	assert_eq(FileAccess.get_file_as_string(SCRATCH.path_join(files[0])), text, "flushed once")


func test_both_sent_back_without_a_restart_are_falls() -> void:
	_clean()
	var sim := Sim.new(self)
	var level := _arena()
	var log: Node = PlaytestLog.attach(level)
	sim.level = own(level)
	await sim.step(5)
	for id in ["p1", "p2"]:  # both sent back standing, as a Blank catch or a rocket miss does
		level.game_state.respawn(sim.player(id))
	await sim.step(2)
	var r: Dictionary = log.rooms[0]
	assert_eq([r.restarts, r.p1.falls, r.p2.falls], [0, 1, 1], "two falls, not a restart")


func test_teardown_writes_and_an_unplayed_level_writes_nothing() -> void:
	_clean()
	var unplayed := _arena()
	PlaytestLog.attach(unplayed)
	add_child(unplayed)
	unplayed.free()
	assert_eq(_files().size(), 0, "never played: no file")
	var sim := Sim.new(self)
	var level := _arena()
	PlaytestLog.attach(level)
	sim.level = own(level)
	await sim.step(20)
	level.free()  # restart, quit or disconnect: the level goes away
	assert_eq(_files().size(), 1)
	var d := _read(SCRATCH.path_join(_files()[0]))
	assert_eq(d.ended, "left")
	assert_false(d.completed)
	assert_near(d.time, 20.0 / 60.0, 0.03)


func test_main_logs_on_the_host_but_not_on_an_online_client() -> void:
	_clean()
	InputSetup.reset_pads()
	var main: Node = own(MAIN.instantiate())
	await wait_physics_frames(3)
	assert_true(main.level.has_node("PlaytestLog"), "offline / host: logged")
	main._set_state("playing")
	await wait_physics_frames(10)
	main._leave_online("")  # a disconnect rebuilds the level
	assert_eq(_files().size(), 1, "the played level was written")
	main.net.mode = "client"
	main._new_level()
	assert_false(main.level.has_node("PlaytestLog"), "an online client doesn't log")
	main.net.mode = ""
