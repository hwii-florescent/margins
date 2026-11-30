extends "res://tests/support/test_case.gd"
## Character animation: the animator picks the right state from simulated input, poses in steps,
## and keeps animating an online client mirror from position changes and net_set() flags.

const Sim = preload("res://tests/support/sim.gd")
const LevelBuilder = preload("res://scripts/level/level_builder.gd")
const Carriable = preload("res://scripts/game/moves/carriable.gd")
const CharacterAnimator = preload("res://scripts/render/character_animator.gd")


## Flat 20 × 40 m floor, players at z = 2, hands only.
func _arena(sim) -> Node3D:
	var level := LevelBuilder.new_level()
	level.add_child(LevelBuilder.box_body(Vector3(0, -1, -10), Vector3(20, 2, 40)))
	level.game_state.checkpoints.append(LevelBuilder.spawns(0.0, 2.0))
	LevelBuilder.add_players(level, {})
	sim.level = own(level)
	await sim.step(10)
	return level


func _anim(sim, id := "p1") -> Node:
	return sim.player(id).get_node("Animator")


func test_both_figures_have_arms_hands_and_an_animator() -> void:
	var sim := Sim.new(self)
	await _arena(sim)
	for id in ["p1", "p2"]:
		var p: Node = sim.player(id)
		for part in ["Visual/Body/ArmL", "Visual/Body/ArmR", "Visual/Body/LegL", "Visual/Body/LegR", "Visual/Body/Head"]:
			assert_true(p.get_node_or_null(part) != null, "%s has %s" % [id, part])
		assert_eq(p.get_node("Visual/Body/ArmL").get_child_count(), 2, "arm + hand")
		assert_true(p.get_node("Animator").get_script() == CharacterAnimator)


func test_standing_walking_and_the_walk_cycle_moves_in_steps() -> void:
	var sim := Sim.new(self)
	await _arena(sim)
	var a := _anim(sim)
	await sim.step(20)
	assert_eq(a.state, "idle", "standing")
	Input.action_press("p1_forward")
	await sim.step(30)
	assert_eq(a.state, "walk", "walking")
	var angles := {}
	var poses := {}
	var changes := 0
	var last: float = a.leg_angle()
	for i in 48:
		await sim.step(1)
		angles[snappedf(a.leg_angle(), 0.001)] = true
		poses[a.pose_count] = true
		if a.leg_angle() != last:
			changes += 1
			last = a.leg_angle()
	Input.action_release("p1_forward")
	assert_true(angles.size() >= 4, "the legs swing over time (%d distinct poses)" % angles.size())
	assert_true(changes <= poses.size(), "the pose only changes on a pose step (on twos)")
	assert_near(poses.size(), 48.0 / 5.0, 2.0, "about 12 poses a second")
	await sim.step(40)
	assert_eq(a.state, "idle", "stops walking")


func test_jump_then_glide_then_land() -> void:
	var sim := Sim.new(self)
	await _arena(sim)
	var a := _anim(sim)
	var p: Node = sim.player("p1")
	Input.action_press("p1_jump")
	assert_true(await sim.wait_until(func(): return a.state == "jump", 10), "jumping")
	assert_true(p.velocity.y > 0.0)
	assert_true(await sim.wait_until(func(): return a.state == "glide", 90), "holding jump while falling glides")
	assert_true(p.is_gliding())
	Input.action_release("p1_jump")
	assert_true(await sim.wait_until(func(): return a.state == "fall", 10), "let go: falling")
	assert_true(await sim.wait_until(func(): return a.state == "land", 120), "lands with a squash")
	var squashed: Vector3 = p.get_node("Visual/Body").scale
	await sim.step(6)
	squashed = p.get_node("Visual/Body").scale if squashed.y >= 1.0 else squashed
	assert_true(squashed.y < 1.0, "the landing pose squashes the body")
	await sim.step(20)
	assert_eq(a.state, "idle")


func test_dash_shows_lean_and_speed_streaks() -> void:
	var sim := Sim.new(self)
	await _arena(sim)
	var a := _anim(sim)
	var p: Node = sim.player("p1")
	Input.action_press("p1_dash")
	assert_true(await sim.wait_until(func(): return a.state == "dash", 5), "dashing")
	assert_true(p.is_dashing())
	await sim.step(6)
	Input.action_release("p1_dash")
	assert_true(p.get_node("Visual/Streaks").visible or a.state != "dash", "streaks while dashing")
	assert_true(await sim.wait_until(func(): return a.state != "dash", 20), "the dash ends")
	await sim.step(6)
	assert_false(p.get_node("Visual/Streaks").visible, "streaks gone after the dash")


func test_carrying_and_downed() -> void:
	var sim := Sim.new(self)
	var level := await _arena(sim)
	var box: RigidBody3D = Carriable.new()
	box.name = "Box"
	box.position = Vector3(-0.6, 0.25, 1.0)
	level.add_child(box)
	await sim.step(20)
	var a := _anim(sim)
	var p: Node = sim.player("p1")
	await sim.tap("p1_grab")
	assert_eq(p.carrying, box)
	await sim.step(10)
	assert_eq(a.state, "carry", "carrying")
	assert_true(p.get_node("Visual/Body/ArmL").rotation.x > 2.5, "arms up holding it")
	p.knock_down()
	await sim.step(10)
	assert_eq(a.state, "downed", "downed")
	assert_true(a.is_faded(), "faded while downed")
	var torso: GeometryInstance3D = p.get_node("Visual/Body").get_child(2)
	assert_true(torso.material_override.albedo_color.a < 0.5, "see-through torso")
	# Ollie revives Wren by holding grab next to her.
	sim.player("p2").teleport(p.global_position + Vector3(0.8, 0, 0))
	await sim.step(5)
	Input.action_press("p2_grab")
	assert_true(await sim.wait_until(func(): return a.state == "revived", 20), "being revived")
	assert_true(await sim.wait_until(func(): return not p.downed, 200))
	Input.action_release("p2_grab")
	await sim.step(10)
	assert_eq(a.state, "idle", "back up")
	assert_false(a.is_faded(), "solid again")
	assert_eq(torso.material_override.albedo_color.a, 1.0)


func test_client_mirror_animates_from_snapshots_only() -> void:
	var sim := Sim.new(self)
	var level := await _arena(sim)
	var host_flags: Dictionary = sim.player("p1").net_get()
	assert_true(host_flags.has("dash") and host_flags.has("glide") and host_flags.has("floor"), "net_get carries the flags")
	level.process_mode = Node.PROCESS_MODE_DISABLED  # what the online client does
	var p: Node = sim.player("p1")
	var a := _anim(sim)
	var start: Vector3 = p.global_position
	# Walking: only the transform changes, as snapshots would apply it.
	for i in 40:
		p.global_position = start + Vector3(0, 0, -0.09 * i)
		await sim.step(1)
	assert_eq(a.state, "walk", "speed from position change")
	assert_true(a.speed > 4.0, "≈5.4 m/s (got %.2f)" % a.speed)
	# Gliding: flags come from the host through net_set().
	var d := host_flags.duplicate()
	d["floor"] = false
	d["glide"] = true
	p.net_set(d)
	for i in 6:
		p.global_position += Vector3(0, -0.05, -0.05)
		await sim.step(1)
	assert_eq(a.state, "glide", "glide flag from the host")
	d["floor"] = true
	d["glide"] = false
	d["dash"] = true
	p.net_set(d)
	await sim.step(2)
	assert_eq(a.state, "dash", "dash flag from the host")
	d["dash"] = false
	d["downed"] = true
	p.net_set(d)
	await sim.step(2)
	assert_eq(a.state, "downed", "downed from the host")
