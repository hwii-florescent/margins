extends "res://tests/support/test_case.gd"

const Sim = preload("res://tests/support/sim.gd")
const LevelBuilder = preload("res://scripts/level/level_builder.gd")
const Player = preload("res://scripts/game/player.gd")


## Flat 20 × 40 m floor, players at z = 2, hands only.
func _arena(sim) -> Node3D:
	var level := LevelBuilder.new_level()
	level.add_child(LevelBuilder.box_body(Vector3(0, -1, -10), Vector3(20, 2, 40)))
	level.game_state.checkpoints.append(LevelBuilder.spawns(0.0, 2.0))
	LevelBuilder.add_players(level, {})
	sim.level = own(level)
	await sim.step(10)
	return level


func test_partner_revives_by_holding_grab_for_two_seconds() -> void:
	var sim := Sim.new(self)
	await _arena(sim)
	var wren := sim.player("p1")
	var ollie := sim.player("p2")
	ollie.knock_down()
	assert_true(ollie.downed)
	var z0 := sim.z("p2")
	Input.action_press("p2_forward")
	await sim.step(30)
	Input.action_release("p2_forward")
	assert_near(sim.z("p2"), z0, 0.01, "downed: can't move")
	Input.action_press("p1_grab")
	await sim.step(int(60 * (Player.REVIVE_TIME - 0.3)))
	assert_true(ollie.downed, "not yet")
	assert_true(ollie._ring.visible and ollie._ring.lit_segments() > 6, "progress ring fills (%d)" % ollie._ring.lit_segments())
	await sim.step(30)
	assert_false(ollie.downed, "revived after ~2 s")
	assert_false(ollie._ring.visible, "ring hidden")
	Input.action_release("p1_grab")
	assert_false(wren.downed)


func test_revive_needs_range_and_a_steady_hold() -> void:
	var sim := Sim.new(self)
	await _arena(sim)
	var ollie := sim.player("p2")
	ollie.knock_down()
	sim.player("p1").teleport(Vector3(-2.5, 0.1, 2.0))
	await sim.step(5)
	Input.action_press("p1_grab")
	await sim.step(150)
	assert_true(ollie.downed, "3 m away: too far")
	Input.action_release("p1_grab")
	sim.player("p1").teleport(Vector3(-0.6, 0.1, 2.0))
	await sim.step(5)
	Input.action_press("p1_grab")
	await sim.step(80)
	Input.action_release("p1_grab")
	await sim.step(5)
	assert_eq(ollie.revive_progress, 0.0, "letting go resets the ring")
	Input.action_press("p1_grab")
	await sim.step(80)
	assert_true(ollie.downed, "a fresh 2 s is needed")
	Input.action_release("p1_grab")


func test_both_downed_respawn_at_the_checkpoint() -> void:
	var sim := Sim.new(self)
	var level := await _arena(sim)
	for id in ["p1", "p2"]:
		sim.player(id).teleport(Vector3(0, 0.1, -12.0))
	await sim.step(5)
	sim.player("p1").knock_down()
	assert_true(sim.player("p1").downed)
	sim.player("p2").knock_down()
	await sim.step(2)
	for id in ["p1", "p2"]:
		assert_false(sim.player(id).downed, id + " back up")
		assert_near(sim.z(id), 2.0, 0.2, id + " at the checkpoint")
	assert_eq(level.game_state.respawns, 2)
