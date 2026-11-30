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


func test_ping_marks_the_aimed_point_for_three_seconds() -> void:
	var sim := Sim.new(self)
	await _arena(sim)
	var wren := sim.player("p1")
	var ollie := sim.player("p2")
	assert_false(wren.ping_marker.visible)
	await sim.tap("p1_ping")
	var mark: Node3D = wren.ping_marker
	assert_true(mark.visible, "ping shows")
	assert_near(mark.global_position.y, 0.0, 0.05, "on the floor")
	assert_true(mark.global_position.z < wren.global_position.z - 2.0, "ahead of Wren (%.2f)" % mark.global_position.z)
	await sim.tap("p2_ping")
	assert_true(ollie.ping_marker.visible and ollie.ping_marker != mark, "Ollie has his own")
	await sim.step(int(60 * 2.6))
	assert_true(mark.visible, "still there at ~2.7 s")
	await sim.step(30)
	assert_false(mark.visible, "gone after 3 s")
	# One per player: pinging again moves the same marker.
	assert_true(await sim.walk_to_z(["p1"], -4.0))
	await sim.tap("p1_ping")
	assert_true(wren.ping_marker == mark and mark.visible)
	assert_true(mark.global_position.z < -6.0, "moved to the new point")
