extends "res://tests/support/test_case.gd"
## Chapter 2 zipline relay: with the doors already cut, one player alone still can't jump down either leg
## (14 m with a 3.5 m drop) without Wren's zipline.

const Ch2Sim = preload("res://tests/support/ch2_sim.gd")


func test_relay_legs_need_the_zipline() -> void:
	# Doors already cut: only the drop to the next platform is left, and it is past a jump alone.
	var sim := Ch2Sim.new(self)
	sim.build_ch2()
	await sim.step(5)
	sim.part("Door1").release()
	sim.part("Door2").release()
	await sim.step(60)
	var plats: Array = sim.data["platforms"]
	for leg in [[2, 3], [3, 4]]:
		var from: Array = plats[leg[0]]
		var to: Array = plats[leg[1]]
		# both players move alike, so Wren stands in for either
		assert_false(await sim.solo_can_cross("p1", Vector3(-3.0, from[2] + 0.1, from[1] + 3.5), from[1], to[0], to[2]),
			"jumped down relay leg %d without a zipline" % (leg[0] - 1))

