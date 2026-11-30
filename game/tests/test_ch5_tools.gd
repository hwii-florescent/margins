extends "res://tests/support/test_case.gd"
## Chapter 5 tool rules: pencil sketches last SKETCH_TIME and one at a time, the pencil won't trace
## mid-air or from a sketch, ink makes a sketch permanent and runs out, the swap trades the tools
## (and the HUD text), and the Blank erases lines and resets the room when it catches someone.

const Registry = preload("res://scripts/chapters/registry.gd")
const Ch5 = preload("res://scripts/chapters/ch5/build.gd")
const PencilTool = preload("res://scripts/chapters/ch5/pencil_tool.gd")
const InkTool = preload("res://scripts/chapters/ch5/ink_tool.gd")
const Blank = preload("res://scripts/chapters/ch5/blank.gd")


func _level() -> Node3D:
	var level: Node3D = own(Registry.build("ch5"))
	await wait_physics_frames(20)
	return level


func test_pencil_sketch_is_solid_for_a_few_seconds_then_fades() -> void:
	var level := await _level()
	var line: Node = level.by_name["line_1a"]
	var pencil: Node = level.players["p1"].tool
	assert_true(line.is_line())
	assert_true(line.body.get_child(0).disabled, "a construction line isn't solid")
	pencil._apply(line)
	assert_true(line.is_sketched() and not line.body.get_child(0).disabled, "traced: a solid sketch")
	await wait_physics_frames(int(PencilTool.SKETCH_TIME * 60) - 30)
	assert_true(line.is_sketched(), "still there just before the time is up")
	await wait_physics_frames(40)
	assert_true(line.is_line(), "faded back to a line")
	assert_true(line.body.get_child(0).disabled, "and not solid any more")


func test_pencil_keeps_one_sketch_and_wont_trace_from_a_sketch() -> void:
	var level := await _level()
	var pencil: Node = level.players["p1"].tool
	var a: Node = level.by_name["line_1a"]
	var b: Node = level.by_name["line_1b"]
	pencil._apply(a)
	pencil._apply(b)
	assert_true(a.is_line(), "tracing a new line fades the last sketch")
	assert_true(b.is_sketched())
	var wren: Node = level.players["p1"]
	assert_true(pencil.can_trace(wren), "on the ground")
	wren.standing_on = b
	assert_false(pencil.can_trace(wren), "not from a sketch")
	b.ink()
	assert_true(pencil.can_trace(wren), "from ink, yes")


func test_ink_makes_a_sketch_permanent_and_runs_out() -> void:
	var level := await _level()
	var pencil: Node = level.players["p1"].tool
	var ink: Node = level.players["p2"].tool
	assert_eq(ink.ink, Ch5.INK_FIRST_HALF)
	var lines := ["line_1a", "line_1b", "line_2a"].map(func(n): return level.by_name[n])
	assert_false(ink._is_valid(lines[0]), "nothing to ink on a bare line")
	for line in lines:
		line.sketch(PencilTool.SKETCH_TIME)
		if ink._is_valid(line):
			ink._apply(line)
	assert_true(lines[0].is_inked() and lines[1].is_inked(), "inked while sketched")
	assert_true(lines[2].is_sketched(), "no ink left for the third")
	assert_eq(ink.ink, 0)
	assert_true(ink.hud_text().ends_with("Ink left 0"), "HUD shows the count")
	await wait_physics_frames(int(PencilTool.SKETCH_TIME * 60) + 10)
	assert_true(lines[0].is_inked() and not lines[0].body.get_child(0).disabled, "ink doesn't fade")
	assert_true(lines[2].is_line(), "the un-inked sketch faded")
	pencil.active = null


func test_swap_trades_tools_refills_ink_and_flips_cues() -> void:
	var level := await _level()
	var wren: Node = level.players["p1"]
	var ollie: Node = level.players["p2"]
	var line: Node = level.by_name["line_2a"]
	assert_eq(line.cue.who, "wren", "first half: lines are Wren's (pencil)")
	level.players["p2"].tool.ink = 0
	for id in ["p1", "p2"]:
		level.players[id].teleport(level.game_state.checkpoints[1][id] + Vector3(0, 0, Ch5.SWAP_Z - Ch5.SPAWNS[1]))
	await wait_physics_frames(5)
	assert_true(level.by_name["swap"].swapped, "both on the pad: swapped")
	assert_eq(wren.tool.hud_text().split("\n")[0], "Ink", "Wren's HUD: Ink")
	assert_eq(ollie.tool.hud_text().split("\n")[0], "Pencil", "Ollie's HUD: Pencil")
	assert_true(wren.tool.get_parent() == wren and ollie.tool.get_parent() == ollie, "tools moved with them")
	assert_eq(wren.tool.ink, Ch5.INK_SECOND_HALF, "ink refilled")
	assert_eq(line.cue.who, "ollie", "second half: lines are Ollie's")
	line.sketch(1.0)
	assert_eq(line.cue.who, "wren", "and sketches are Wren's to ink")
	assert_false(level.by_name["swap"].wall.visible, "the wall ahead lifts")
	var state: Dictionary = level.by_name["swap"].net_get()
	assert_true(state["swapped"])


func test_only_one_player_on_the_pad_does_not_swap() -> void:
	var level := await _level()
	level.players["p1"].teleport(Vector3(-0.6, 0.1, Ch5.SWAP_Z))
	await wait_physics_frames(10)
	assert_false(level.by_name["swap"].swapped)
	assert_eq(level.players["p1"].tool.display_name, "Pencil")


func test_blank_erases_lines_and_resets_the_room_when_it_catches_someone() -> void:
	var level := await _level()
	var blank: Node = level.by_name["blank"]
	level.game_state.checkpoint = 2
	level.by_name["swap"].swap()
	var ink: Node = level.players["p1"].tool
	assert_false(blank.visible, "hidden until someone goes on")
	level.players["p2"].teleport(Vector3(0.6, 0.1, Ch5.BLANK_TRIGGER_Z - 0.5))
	level.players["p1"].teleport(Vector3(-0.6, 0.1, Ch5.BLANK_TRIGGER_Z - 0.5))
	await wait_physics_frames(2)
	assert_true(blank.running and blank.visible, "it appears behind them")
	var line: Node = level.by_name["line_2a"]
	line.sketch(30.0)
	ink._apply(line)
	assert_eq(ink.ink, Ch5.INK_SECOND_HALF - 1)
	var z0: float = blank.front_z
	await wait_physics_frames(60)
	assert_near(blank.front_z, z0 - Blank.SPEED, 0.05, "advances SPEED m/s")
	for id in ["p1", "p2"]:
		level.players[id].teleport(Vector3(0.6 if id == "p2" else -0.6, 0.1, -54.0))
	blank.front_z = line.near_z() - 0.01
	await wait_physics_frames(1)
	assert_true(line.is_erased(), "erases the line it reaches")
	var respawns: int = level.game_state.respawns
	level.players["p1"].teleport(Vector3(-0.6, 0.1, blank.front_z + 1.0))
	await wait_physics_frames(2)
	assert_false(blank.running, "caught: the room resets")
	assert_true(line.is_line(), "lines back")
	assert_eq(ink.ink, Ch5.INK_SECOND_HALF, "ink back")
	assert_eq(level.game_state.respawns, respawns + 2, "both respawn")
	assert_near(level.players["p1"].global_position.z, Ch5.SPAWNS[2], 0.5, "at the checkpoint")
