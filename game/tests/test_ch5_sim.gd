extends "res://tests/support/test_case.gd"
## Chapter 5 played with simulated input only: start to goal through the swap and the Blank, and
## Wren alone with the pencil can't cross the first gap.

const Sim = preload("res://tests/support/sim.gd")
const Registry = preload("res://scripts/chapters/registry.gd")
const Ch5 = preload("res://scripts/chapters/ch5/build.gd")

const BOTH := ["p1", "p2"]


## Sim helpers used here beyond the shared contract (step, tap, wait_until, walk_until, walk_to_z).
func _p(sim: Sim, id: String) -> CharacterBody3D:
	return sim.level.players[id]


func _z(sim: Sim, id: String) -> float:
	return _p(sim, id).global_position.z


func _sim() -> Sim:
	var sim := Sim.new(self)
	sim.level = own(Registry.build("ch5"))
	await sim.step(10)
	return sim


func _line(sim: Sim, name: String) -> Node:
	return sim.level.by_name[name]


## The far (−Z) end of a line.
func _far_end(sim: Sim, name: String) -> float:
	var line := _line(sim, name)
	return line.near_z() - line.size.z


## Hops `ids` forward to `target_z`, then waits until they've landed.
func _hop_to(sim: Sim, ids: Array, target_z: float) -> bool:
	if not await sim.walk_to_z(ids, target_z, true):
		return false
	return await sim.wait_until(func(): return ids.all(func(id): return _p(sim, id).is_on_floor()), 120)


## One crossing: `pencil` traces the first line from the ledge, `ink` inks it, both hop onto it,
## `pencil` traces the second line from the ink, both hop across before it fades.
func _crossing(sim: Sim, index: int, pencil: String, ink: String, land_z: float) -> bool:
	var a := _line(sim, "line_%da" % index)
	var b := _line(sim, "line_%db" % index)
	await sim.tap(pencil + "_tool")
	if not a.is_sketched():
		return false
	await sim.tap(ink + "_tool")
	if not a.is_inked():
		return false
	if not await _hop_to(sim, BOTH, _far_end(sim, "line_%da" % index) + 1.0):
		return false
	await sim.tap(pencil + "_tool")
	if not b.is_sketched():
		return false
	return await _hop_to(sim, BOTH, land_z)


func test_chapter5_start_to_goal_with_inputs() -> void:
	var sim := await _sim()
	var swap: Node = sim.level.by_name["swap"]
	var blank: Node = sim.level.by_name["blank"]

	# Room 1 · sketch bridge: Wren pencils, Ollie inks.
	assert_true(await sim.walk_to_z(BOTH, Ch5.CROSSINGS[0] + 0.6), "both at the first gap")
	assert_true(await _crossing(sim, 1, "p1", "p2", Ch5.SPAWNS[1]), "sketch, ink, sketch, cross")
	assert_eq(sim.level.game_state.checkpoint, 1)
	assert_eq(_p(sim, "p2").tool.ink, Ch5.INK_FIRST_HALF - 1, "one ink used")

	# The swap.
	assert_true(await sim.walk_to_z(BOTH, Ch5.SWAP_Z), "both walk onto the swap pad")
	assert_true(await sim.wait_until(func(): return swap.swapped, 30), "both on the pad: they trade")
	assert_eq(_p(sim, "p1").tool.display_name, "Ink")
	assert_eq(_p(sim, "p2").tool.display_name, "Pencil")
	assert_eq(_p(sim, "p1").tool.ink, Ch5.INK_SECOND_HALF, "ink refilled")

	# Room 2 · the Blank: Ollie pencils, Wren inks, two crossings with two inks.
	assert_true(await sim.walk_to_z(BOTH, Ch5.CROSSINGS[1] + 0.6), "both at the Blank's first gap")
	assert_true(blank.running, "the Blank is coming")
	assert_true(await _crossing(sim, 2, "p2", "p1", Ch5.CROSSINGS[2] + 1.2), "first Blank crossing")
	assert_true(await _crossing(sim, 3, "p2", "p1", Ch5.GOAL_Z), "second Blank crossing, on to the goal")
	await sim.step(5)
	assert_eq(_p(sim, "p1").tool.ink, 0, "every drop of ink used")
	assert_true(blank.running and blank.front_z > Ch5.CROSSINGS[1] - Ch5.CROSSING, "outran the Blank")
	assert_true(sim.level.game_state.completed, "chapter complete")
	assert_eq(sim.level.game_state.respawns, 0, "nobody fell or got caught")


func test_wren_alone_with_the_pencil_cannot_cross() -> void:
	var sim := await _sim()
	var a := _line(sim, "line_1a")
	var b := _line(sim, "line_1b")
	var wren := _p(sim, "p1")
	await sim.walk_to_z(["p1"], Ch5.CROSSINGS[0] + 0.6)
	assert_true(wren.tool.current_target(wren) == a, "from the ledge only the first line is in reach")
	await sim.tap("p1_tool")
	assert_true(a.is_sketched())
	assert_true(await _hop_to(sim, ["p1"], _far_end(sim, "line_1a") + 1.0), "she can stand on her own sketch")
	assert_true(wren.standing_on == a)
	await sim.tap("p1_tool")
	assert_true(b.is_line(), "but can't trace from it")
	var respawns: int = sim.level.game_state.respawns
	await sim.walk_until(["p1"], "forward", func(id): return _z(sim, id) <= Ch5.SPAWNS[1] or sim.level.game_state.respawns > respawns, true)
	assert_eq(sim.level.game_state.respawns, respawns + 1, "she falls in")
	assert_true(sim.level.game_state.checkpoint == 0, "never reached the far side")


func test_one_friend_alone_is_held_at_the_swap_wall() -> void:
	var sim := await _sim()
	_p(sim, "p1").teleport(sim.level.game_state.checkpoints[1]["p1"])
	await sim.step(10)
	assert_false(await sim.walk_to_z(["p1"], Ch5.WALL_Z - 1.0), "the paper wall holds her")
	assert_false(sim.level.by_name["swap"].swapped, "no trade without Ollie")
	assert_eq(_p(sim, "p1").tool.display_name, "Pencil")
