extends "res://tests/support/test_case.gd"
## Nobody crosses a lava gap alone. Each attempt is a best effort: full run-up, a coyote jump at the
## last possible moment (after leaving the ledge), and a held glide.

const Sim = preload("res://tests/support/sim.gd")
const LevelData = preload("res://scripts/level/level_data.gd")


func test_solo_jump_and_glide_cannot_cross_any_gap() -> void:
	var gaps: Array = LevelData.chapter_one()["gaps"]
	for gap in gaps:
		var sim := Sim.new(self)
		sim.build()
		await sim.step(5)
		var start := Vector3(-0.6, gap["floor"] + 0.1, gap["near"] + 4.0)
		assert_false(await sim.solo_can_cross("p1", start, gap["near"], gap["far"], gap["floor"]), "crossed the gap at %.0f from the ledge" % gap["near"])
		cleanup()
		await sim.step(2)


func test_an_asleep_caterpillar_is_no_launch_pad() -> void:
	# Wren colors a caterpillar herself (it stays asleep without Ollie) and runs off its head.
	var gaps: Array = LevelData.chapter_one()["gaps"]
	for gap in gaps:
		var sim := Sim.new(self)
		sim.build()
		await sim.step(5)
		var cat: Node = sim.drawing(gap["caterpillar"])
		sim.player("p1").tool.rules.color(cat)
		assert_false(cat.is_outline())
		sim.player("p1").teleport(cat.tail + Vector3(-0.6, 0.7, -0.4))
		await sim.step(10)
		assert_false(await sim.best_solo_jump("p1", gap["far"]), "launched off the asleep %s" % gap["caterpillar"])
		cleanup()
		await sim.step(2)
