extends "res://tests/support/test_case.gd"
## Chapter 2 zipline relay: no one gets past a door wall without Ollie's cut by jumping around the wall's end.

const Ch2Sim = preload("res://tests/support/ch2_sim.gd")


func test_relay_doors_cant_be_jumped_around() -> void:
	var sim := Ch2Sim.new(self)
	sim.build_ch2()
	await sim.step(5)
	sim.player("p2").teleport(Vector3(0, 0.1, -20.0))
	var floor_edge: float = sim.Ch2.WIDTH / 2.0   # where the floor ends: a wall that stops here can be jumped around
	var wall_end: float = floor_edge + sim.Ch2.Parts.EDGE_WING
	for door in sim.data["doors"]:
		for side in [-1.0, 1.0]:
			for edge in ([floor_edge, wall_end] if side > 0.0 else [floor_edge]):  # the wings are symmetric
				var start := Vector3(side * 4.6, door["y"] + 0.1, door["z"] + 2.5)
				assert_false(await sim.solo_can_go_around("p1", start, door["z"] + 0.2, door["z"] - 0.2, side * edge),
					"jumped around the door wall at z %s, x %s" % [door["z"], side * edge])
