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


func test_dash_bursts_along_facing_then_cools_down() -> void:
	var sim := Sim.new(self)
	await _arena(sim)
	var p := sim.player("p1")
	var z0 := sim.z("p1")
	await sim.tap("p1_dash")
	await sim.step(30)
	var dashed := z0 - sim.z("p1")
	assert_near(dashed, Player.DASH_SPEED * Player.DASH_TIME, 0.4, "one dash ≈ 2 m forward")
	assert_near(p.global_position.x, -0.6, 0.01, "straight along facing")
	# Pressed again during the cooldown: nothing.
	await sim.tap("p1_dash")
	await sim.step(10)
	assert_near(sim.z("p1"), z0 - dashed, 0.01, "no dash during the cooldown")
	await sim.step(int(Player.DASH_COOLDOWN * 60.0))
	assert_eq(p.dash_cooldown, 0.0)
	await sim.tap("p1_dash")
	await sim.step(30)
	assert_near(z0 - sim.z("p1"), dashed * 2.0, 0.4, "dash works again after the cooldown")


func test_dash_follows_facing_sideways() -> void:
	var sim := Sim.new(self)
	await _arena(sim)
	Input.action_press("p2_right")
	await sim.step(3)
	Input.action_release("p2_right")
	await sim.step(30)
	var x0: float = sim.player("p2").global_position.x
	await sim.tap("p2_dash")
	await sim.step(30)
	assert_true(sim.player("p2").global_position.x - x0 > 1.5, "dashed to the right")


## Best solo attempt with a dash: full run-up, coyote jump at the last moment, dash at the top, glide.
func _dash_jump(sim, far_edge: float, dash_at_apex: bool) -> bool:
	var p: CharacterBody3D = sim.player("p1")
	var respawns: int = sim.level.game_state.respawns
	var jumped := false
	var dashed := false
	var crossed := false
	Input.action_press("p1_forward")
	for i in 400:
		if not jumped and not p.is_on_floor() and p.velocity.y <= 0.0:
			Input.action_press("p1_jump")
			jumped = true
		elif jumped and not dashed and (not dash_at_apex or p.velocity.y <= 0.0):
			Input.action_press("p1_dash")
			dashed = true
		if p.global_position.z <= far_edge and p.is_on_floor():
			crossed = true
			break
		if sim.level.game_state.respawns > respawns:
			break
		await sim.step(1)
	Input.action_release("p1_forward")
	Input.action_release("p1_jump")
	Input.action_release("p1_dash")
	await sim.step(2)
	return crossed


func test_dash_jump_glide_cannot_cross_any_chapter1_gap() -> void:
	const LevelData = preload("res://scripts/level/level_data.gd")
	for gap in LevelData.chapter_one()["gaps"]:
		for at_apex in [false, true]:
			var sim := Sim.new(self)
			sim.build()
			await sim.step(5)
			sim.player("p1").teleport(Vector3(-0.6, gap["floor"] + 0.1, gap["near"] + 4.0))
			await sim.step(5)
			assert_false(await _dash_jump(sim, gap["far"], at_apex), "dash crossed the gap at %.0f" % gap["near"])
			cleanup()
			await sim.step(2)
