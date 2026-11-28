extends "res://tests/support/test_case.gd"
## Respawn at the last checkpoint; the chapter completes only with both players in the goal.

const Sim = preload("res://tests/support/sim.gd")
const LevelData = preload("res://scripts/level/level_data.gd")


func test_lava_respawns_at_last_checkpoint() -> void:
	var sim := Sim.new(self)
	sim.build()
	await sim.start_room(2)
	await sim.walk_until(["p2"], "back", func(_id): return sim.level.game_state.respawns > 0)
	assert_eq(sim.level.game_state.respawns, 1)
	assert_near(sim.z("p2"), sim.spawn_z(1), 0.5, "back at the room 2 checkpoint")


func test_goal_needs_both_players() -> void:
	var sim := Sim.new(self)
	sim.build()
	await sim.step(5)
	var goal_z: float = LevelData.chapter_one()["goal_z"]
	sim.player("p1").teleport(Vector3(-0.6, 10.6, goal_z))
	await sim.step(10)
	assert_false(sim.level.game_state.completed, "one player isn't enough")
	sim.player("p2").teleport(Vector3(0.6, 10.6, goal_z))
	await sim.step(10)
	assert_true(sim.level.game_state.completed)
