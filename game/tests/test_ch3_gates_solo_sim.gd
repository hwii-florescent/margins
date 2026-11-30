extends "res://tests/support/test_case.gd"
## Chapter 3: one player alone can't get past the magenta gate (the bell) or the hull (the cannonball) by
## jumping around their ends.

const Ch3Sim = preload("res://tests/support/ch3_sim.gd")


func test_no_one_jumps_around_the_gate_or_the_hull() -> void:
	var sim := Ch3Sim.new(self)
	sim.build_ch3()
	await sim.step(10)
	var data: Dictionary = sim.Ch3.layout()
	sim.player("p2").teleport(Vector3(0, 0.1, -28.0))   # Ollie waits on the far side of the gutter, out of the way
	for block in ["gate", "hull"]:
		var center: Vector3 = data[block]["center"]
		var size: Vector3 = data[block]["size"]
		if block == "hull":
			sim.level.by_name["Gate"].set_solid(false)   # the hull is the next thing in the way
		for side in [-1.0, 1.0]:
			var start := Vector3(side * 4.6, 0.1, center.z + size.z / 2.0 + 3.0)
			assert_false(await sim.solo_can_go_around("p1", start, center.z + size.z / 2.0, center.z - size.z / 2.0, side * size.x / 2.0),
				"jumped around the %s's end at x %s" % [block, side])
	assert_true(sim.level.by_name["Hull"].solid)

