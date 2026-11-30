extends "res://tests/support/test_case.gd"
## Every menu entry builds a playable level: both players, a game state with a start checkpoint, an id and a title.

const Registry = preload("res://scripts/chapters/registry.gd")


func test_every_entry_builds_a_level() -> void:
	for id in Registry.ids():
		var level: Node3D = own(Registry.build(id))
		await wait_physics_frames(2)
		assert_eq(level.id, id)
		assert_true(level.title != "", id + " has a title")
		assert_true(level.players.has("p1") and level.players.has("p2"), id + " has both players")
		assert_true(level.game_state.checkpoints.size() >= 1, id + " has a start checkpoint")
		level.free()
