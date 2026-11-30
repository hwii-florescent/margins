extends "res://tests/support/test_case.gd"
## Chapter 2 tool rules: Tape Gun strip limit and kinds, straps, the crate anchor, Scissors snipping tape.

const Ch2Sim = preload("res://tests/support/ch2_sim.gd")


func _level() -> Ch2Sim:
	var sim := Ch2Sim.new(self)
	sim.build_ch2()
	await sim.step(5)
	return sim


func _tape_between(sim: Ch2Sim, first: String, second: String) -> Node:
	sim.tape()._apply(sim.part(first))
	sim.tape()._apply(sim.part(second))
	return sim.part(first).strip


func test_a_third_strip_removes_the_oldest() -> void:
	var sim: Ch2Sim = await _level()
	var tape: Node = sim.tape()
	var zip1 := _tape_between(sim, "Zip1Start", "Zip1End")
	var zip2 := _tape_between(sim, "Zip2Start", "Zip2End")
	assert_eq(tape.order.size(), 2)
	var bridge := _tape_between(sim, "BridgeStart", "BridgeEnd")
	assert_eq(tape.order.size(), 2, "still two strips")
	assert_eq(tape.order, [zip2, bridge], "the oldest went")
	assert_eq(zip1, bridge, "the pool reused the oldest strip")
	assert_true(sim.part("Zip1Start").is_available() and sim.part("Zip1End").is_available(), "its anchors are free again")


func test_strip_kind_follows_the_slope() -> void:
	var sim: Ch2Sim = await _level()
	assert_eq(_tape_between(sim, "Zip1Start", "Zip1End").kind, "zipline")
	assert_eq(_tape_between(sim, "BridgeStart", "BridgeEnd").kind, "bridge")


func test_pending_and_used_anchors_cannot_be_shot() -> void:
	var sim: Ch2Sim = await _level()
	var tape: Node = sim.tape()
	tape._apply(sim.part("Zip1Start"))
	assert_false(tape._is_valid(sim.part("Zip1Start")), "the pending anchor")
	tape._apply(sim.part("Zip1End"))
	assert_false(tape._is_valid(sim.part("Zip1End")), "an anchor holding a strip")


func test_strap_holds_the_flap_level_until_snipped() -> void:
	var sim: Ch2Sim = await _level()
	var flap: Node = sim.part("FlapBridge")
	assert_false(sim.part("FlapAnchor").is_available(), "an uncut flap can't be strapped")
	sim.part("FlapCut").cut()
	await sim.wait_until(flap.is_settled, 120)
	var strap := _tape_between(sim, "FlapAnchor", "FarAnchor")
	assert_eq(strap.kind, "strap")
	assert_eq(flap.state, "strapped")
	sim.tape().cut(strap)
	assert_eq(flap.state, "open", "snipping the strap drops the flap again")


func test_crate_anchor_only_works_once_landed() -> void:
	var sim: Ch2Sim = await _level()
	assert_false(sim.part("CrateAnchor").is_available())
	sim.part("RopeCut").cut()
	assert_true(sim.part("Lift").rising, "cutting the rope lifts the lift")
	assert_true(await sim.wait_until(func(): return sim.part("Crate").state == "landed", 120))
	assert_true(sim.part("CrateAnchor").is_available())


func test_scissors_snip_tape_when_no_cut_line_is_in_reach() -> void:
	var sim: Ch2Sim = await _level()
	var bridge := _tape_between(sim, "BridgeStart", "BridgeEnd")
	await sim.start_checkpoint(4)
	await sim.walk_to_z(["p2"], -93.0)
	var scissors: Node = sim.player("p2").tool
	assert_eq(scissors.current_target(sim.player("p2")), bridge)
	await sim.tap("p2_tool")
	assert_eq(bridge.kind, "", "snipped")
	assert_eq(sim.tape().order.size(), 0)


func test_net_state_round_trips() -> void:
	var sim: Ch2Sim = await _level()
	var zip := _tape_between(sim, "Zip1Start", "Zip1End")
	var d: Dictionary = zip.net_get()
	zip.clear()
	zip.net_set(d)
	assert_eq(zip.kind, "zipline")
	assert_eq(zip.a, sim.part("Zip1Start"))
	for n in ["FlapBridge", "Lift", "Crate", "FlapCut"]:
		assert_true(sim.part(n).is_in_group("net_sync"), n + " is synced")
