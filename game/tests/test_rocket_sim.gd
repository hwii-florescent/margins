extends "res://tests/support/test_case.gd"
## Set piece · crayon rocket: Wren colors the missing part, then Ollie fires the booster, at every
## ring. A missed ring sends both back to the pad to retry, with no game over.

const Sim = preload("res://tests/support/sim.gd")
const Rocket = preload("res://scripts/game/rocket.gd")


func test_rocket_flight_with_inputs() -> void:
	var sim := Sim.new(self)
	sim.build()
	await sim.start_room(6)
	assert_true(await sim.room6(), "board, three rings, land, walk off")
	assert_eq(sim.rocket().misses, 0)
	assert_eq(sim.level.game_state.respawns, 0)
	assert_eq(sim.level.game_state.checkpoint, 8, "reached the arena")


func test_no_launch_with_one_player_aboard() -> void:
	var sim := Sim.new(self)
	sim.build()
	await sim.start_room(6)
	var r := sim.rocket()
	await sim.walk_to_z(["p1"], r.path[0].z + 1.0)
	await sim.step(120)
	assert_eq(r.phase, Rocket.Phase.WAITING, "it waits for both")


func test_missed_ring_retries_from_the_pad() -> void:
	var sim := Sim.new(self)
	sim.build()
	await sim.start_room(6)
	var r := sim.rocket()
	await sim.walk_to_z(["p1", "p2"], r.path[0].z + 1.0)
	assert_true(await sim.wait_until(func(): return r.phase == Rocket.Phase.FLYING, 120), "launched")
	# Wren colors the fin but Ollie never fires the booster.
	await sim.wait_until(func(): return r.parts[0].enabled, 60)
	await sim.tap("p1_tool")
	assert_true(await sim.wait_until(func(): return r.misses > 0, 900), "missed ring 1")
	assert_eq(r.phase, Rocket.Phase.WAITING, "back on the pad")
	assert_true(r.position.is_equal_approx(r.path[0]))
	assert_true(r.parts[0].is_outline(), "the part is missing again")
	assert_eq(sim.level.game_state.checkpoint, 7)
	for id in ["p1", "p2"]:
		assert_near(sim.z(id), sim.spawn_z(7), 0.5, id + " respawned at the pad")
	# and the retry works
	assert_true(await sim.room6(), "retry succeeds")


func test_booster_needs_the_part_first() -> void:
	var sim := Sim.new(self)
	sim.build()
	await sim.start_room(6)
	var r := sim.rocket()
	await sim.walk_to_z(["p1", "p2"], r.path[0].z + 1.0)
	await sim.wait_until(func(): return r.phase == Rocket.Phase.FLYING, 120)
	await sim.tap("p2_tool")
	assert_false(r.booster.is_firing(), "Ollie can't fire before Wren colors the part")
