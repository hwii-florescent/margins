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
const Carriable = preload("res://scripts/game/moves/carriable.gd")
const Heavy = preload("res://scripts/game/moves/heavy.gd")


func test_pick_up_carry_overhead_and_throw() -> void:
	var sim := Sim.new(self)
	var level := await _arena(sim)
	var box: RigidBody3D = Carriable.new()
	box.name = "Box"
	box.position = Vector3(-0.6, 0.25, 1.0)
	level.add_child(box)
	await sim.step(20)
	var p := sim.player("p1")
	await sim.tap("p1_grab")
	assert_eq(p.carrying, box, "grab picks up the box in front")
	assert_near(box.global_position.y, p.global_position.y + Player.CARRY_HEIGHT, 0.05, "carried overhead")
	assert_true(await sim.walk_to_z(["p1"], -2.0))
	assert_near(box.global_position.z, p.global_position.z, 0.05, "it comes along")
	# Hands full: no jumping.
	Input.action_press("p1_jump")
	await sim.step(20)
	Input.action_release("p1_jump")
	assert_true(p.global_position.y < 0.1, "can't jump while carrying")
	var throw_z := p.global_position.z
	await sim.tap("p1_grab")
	assert_eq(p.carrying, null)
	await sim.step(120)
	assert_true(box.global_position.z < throw_z - 2.0, "thrown forward (landed at %.2f)" % box.global_position.z)
	assert_true(box.global_position.y < 0.5, "landed on the floor")
	# Pick it up again from where it fell, then drop it by getting knocked down.
	assert_true(await sim.walk_until(["p1"], "forward", func(_id): return p.global_position.z < box.global_position.z + 0.8))
	await sim.tap("p1_grab")
	assert_eq(p.carrying, box, "picked up again")
	p.knock_down()
	assert_eq(p.carrying, null, "knocked down drops it")


func _trunk(level: Node3D) -> Node3D:
	var trunk: CharacterBody3D = Heavy.new()
	trunk.name = "Trunk"
	trunk.position = Vector3(0, 0, 0.0)  # back face at z = 0.5, players at z = 2
	level.add_child(trunk)
	return trunk


func _push(sim, ids: Array, directions: Array, frames: int, grab := true) -> void:
	for i in ids.size():
		if grab:
			Input.action_press(ids[i] + "_grab")
		Input.action_press(ids[i] + "_" + directions[i])
	await sim.step(frames)
	for i in ids.size():
		Input.action_release(ids[i] + "_grab")
		Input.action_release(ids[i] + "_" + directions[i])
	await sim.step(10)


func test_heavy_moves_only_when_both_grab_and_walk_the_same_way() -> void:
	var sim := Sim.new(self)
	var level := await _arena(sim)
	var trunk := _trunk(level)
	await sim.step(10)
	var z0 := trunk.global_position.z
	# Alone with grab held: it doesn't budge.
	await _push(sim, ["p1"], ["forward"], 120)
	assert_near(trunk.global_position.z, z0, 0.05, "one player can't move it")
	# Both pushing without grabbing: still nothing.
	await _push(sim, ["p1", "p2"], ["forward", "forward"], 90, false)
	assert_near(trunk.global_position.z, z0, 0.05, "pushing without grab does nothing")
	# Both grab, opposite ways: nothing.
	await _push(sim, ["p1", "p2"], ["left", "right"], 30)
	assert_near(trunk.global_position.z, z0, 0.05, "pulling apart does nothing")
	assert_near(trunk.global_position.x, 0.0, 0.05)
	# Walk both back to the trunk, then both grab and push forward.
	for id in ["p1", "p2"]:
		sim.player(id).teleport(Vector3(-0.6 if id == "p1" else 0.6, 0.1, z0 + 1.0))
	await sim.step(10)
	await _push(sim, ["p1", "p2"], ["forward", "forward"], 120)
	assert_true(trunk.global_position.z < z0 - 3.0, "both together move it (z %.2f)" % trunk.global_position.z)
	# And pull it back.
	var z1 := trunk.global_position.z
	for id in ["p1", "p2"]:
		sim.player(id).teleport(Vector3(-0.6 if id == "p1" else 0.6, 0.1, z1 + 0.95))
	await sim.step(10)
	await _push(sim, ["p1", "p2"], ["back", "back"], 60)
	assert_true(trunk.global_position.z > z1 + 1.0, "both pull it back (z %.2f)" % trunk.global_position.z)
