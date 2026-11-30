extends "res://tests/support/test_case.gd"
## Chapter 3 room 1: Ollie alone can't get across the gutter off his own bubble; Wren's POW is needed.
## He must fall at least 1 m short of the far edge (he falls about 1.45 m short), so a small change to the moves
## doesn't open it.

const Ch3Sim = preload("res://tests/support/ch3_sim.gd")


func test_ollie_alone_cannot_cross_the_gutter() -> void:
	var sim := Ch3Sim.new(self)
	sim.build_ch3()
	await sim.step(10)
	assert_true(await sim.walk_to_z(["p2"], -7.3))
	await sim.tap("p2_tool")
	var bubble: Node3D = sim.speech().bubbles[0]
	assert_true(await sim.hop_onto(["p2"], bubble, bubble), "rides his bubble")
	assert_eq(sim.speech().use(sim.player("p2")), null, "can't shout from a bubble")
	var far: float = sim.Ch3.layout()["gutter"]["far"]
	var reach: float = await sim.ollie_gutter_reach()
	assert_true(reach > far + 1.0, "off his own risen bubble Ollie gets to z %.2f, within 1 m of the far edge %.2f" % [reach, far])

