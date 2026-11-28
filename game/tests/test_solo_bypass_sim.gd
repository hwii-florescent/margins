extends "res://tests/support/test_case.gd"
## Nobody crosses a lava gap alone: a full run-up, a jump at the very edge and a held glide still fall short.

const Sim = preload("res://tests/support/sim.gd")

## [start checkpoint, near edge z, far edge z] for every lava gap in the chapter
const GAPS := [[0, -8.0, -16.0], [2, -36.0, -44.0], [3, -47.0, -55.0], [4, -58.0, -66.0]]


func test_solo_jump_and_glide_cannot_cross_any_gap() -> void:
	for gap in GAPS:
		var sim := Sim.new(self)
		sim.build()
		await sim.step(5)
		var checkpoint: int = gap[0]
		var near_edge: float = gap[1]
		var far_edge: float = gap[2]
		sim.level.game_state.checkpoint = checkpoint
		sim.player("p1").teleport(sim.level.game_state.checkpoints[checkpoint]["p1"])
		await sim.step(5)
		assert_true(sim.z("p1") > near_edge, "starts before the gap at %.0f" % near_edge)

		var reached_far := false
		var jumped := false
		Input.action_press("p1_forward")
		for i in 300:
			var p := sim.player("p1")
			if not jumped and p.global_position.z <= near_edge + 0.35:
				Input.action_press("p1_jump")  # jump at the last moment and hold to glide
				jumped = true
			if p.global_position.z <= far_edge and p.is_on_floor():
				reached_far = true
			if sim.level.game_state.respawns > 0:
				break
			await sim.step(1)
		Input.action_release("p1_forward")
		Input.action_release("p1_jump")
		assert_true(jumped, "reached the edge of the gap at %.0f" % near_edge)
		assert_false(reached_far, "crossed the gap at %.0f alone" % near_edge)
		assert_eq(sim.level.game_state.respawns, 1, "fell into the lava of the gap at %.0f" % near_edge)
		cleanup()
		await sim.step(2)
