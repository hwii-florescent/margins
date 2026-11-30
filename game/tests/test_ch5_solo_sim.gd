extends "res://tests/support/test_case.gd"
## Chapter 5 with one player alone, using the strongest solo chains (sim.solo_can_cross,
## sim.solo_can_go_around): the line gaps and the swap wall hold without the other friend.

const Sim = preload("res://tests/support/sim.gd")
const Registry = preload("res://scripts/chapters/registry.gd")
const Ch4 = preload("res://scripts/chapters/ch4/build.gd")
const Ch5 = preload("res://scripts/chapters/ch5/build.gd")


func _sim() -> Sim:
	var sim := Sim.new(self)
	sim.level = own(Registry.build("ch5"))
	await sim.step(10)
	return sim


## Makes a construction line solid for good (sketched, then inked), the most a solo player could
## have under them.
func _ink(sim: Sim, name: String) -> Node:
	var line: Node = sim.level.by_name[name]
	line.sketch(1.0)
	line.ink()
	return line


func test_one_friend_alone_cannot_get_round_the_swap_wall() -> void:
	var sim := await _sim()
	var near := Ch5.WALL_Z + 0.2
	var far := Ch5.WALL_Z - 0.2
	for side in [1.0, -1.0]:
		var start := Vector3(side * (Ch5.WIDTH / 2.0 - 0.4), 0.1, Ch5.WALL_Z + 3.0)
		for edge in [Ch5.WIDTH / 2.0, Ch5.WIDTH / 2.0 + Ch4.OVERHANG]:
			assert_false(await sim.solo_can_go_around("p1", start, near, far, side * edge),
				"no jump round the swap wall's end at x = %.1f" % (side * edge))
	assert_false(sim.level.by_name["swap"].swapped, "no trade without Ollie")


func test_no_solo_jump_skips_a_line() -> void:
	var sim := await _sim()
	var near: float = Ch5.CROSSINGS[0]
	var a := _ink(sim, "line_1a")
	var a_far: float = a.near_z() - a.size.z
	# From the end of the first line (a sketch is the most Wren alone can stand on) to the far ledge.
	assert_false(await sim.solo_can_cross("p1", Vector3(0, 0.1, a.near_z() - 2.0), a_far, near - Ch5.CROSSING),
		"the far ledge is out of solo reach from the first line")
	a.reset()
	# From the ledge straight onto the second line.
	var b := _ink(sim, "line_1b")
	assert_false(await sim.solo_can_cross("p1", Vector3(0, 0.1, near + 3.0), near, b.near_z()),
		"the second line is out of solo reach from the ledge")
