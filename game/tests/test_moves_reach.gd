extends "res://tests/support/test_case.gd"
## One player's reach alone, with every move: the budget every co-op gap is sized against
## (about 7.2 m on the flat, plus about 1.8 m per metre the far side is lower; the farthest is a late air dash
## deep in a glide, which stops the fall for the 0.16 s burst).

const Sim = preload("res://tests/support/sim.gd")
const LevelBuilder = preload("res://scripts/level/level_builder.gd")


func _gap(gap: float, drop: float) -> Sim:
	var sim := Sim.new(self)
	var level := LevelBuilder.new_level()
	level.add_child(LevelBuilder.box_body(Vector3(0, -1, 10), Vector3(10, 2, 20)))
	level.add_child(LevelBuilder.box_body(Vector3(0, -drop - 1, -gap - 18), Vector3(10, 2, 36)))
	level.game_state.checkpoints.append(LevelBuilder.spawns(0.0, 8.0))
	LevelBuilder.add_players(level, {})
	sim.level = own(level)
	await sim.step(10)
	sim.player("p2").teleport(Vector3(3, 0.1, 15))
	return sim


func _can_cross(gap: float, drop := 0.0) -> bool:
	var sim := await _gap(gap, drop)
	var crossed: bool = await sim.solo_can_cross("p1", Vector3(-1.2, 0.1, 6.0), 0.0, -gap, -drop)
	cleanup()
	await get_tree().physics_frame
	return crossed


func test_flat_reach_is_about_seven_metres() -> void:
	assert_true(await _can_cross(6.9), "a late air dash in a glide clears 6.9 m (the helper finds it)")
	assert_false(await _can_cross(7.8), "7.8 m on the flat is out of reach alone")


func test_a_ground_dash_off_an_edge_spends_the_air_dash() -> void:
	var sim := await _gap(20.0, 0.0)
	var p: CharacterBody3D = sim.player("p1")
	p.teleport(Vector3(0, 0.1, 0.6))
	await sim.step(20)
	Input.action_press("p1_forward")
	await sim.tap("p1_dash")
	assert_true(await sim.wait_until(func(): return not p.is_on_floor() and not p.is_dashing(), 60), "dashed off the edge")
	await sim.wait_until(func(): return p.dash_cooldown == 0.0, 120)
	await sim.tap("p1_dash")
	assert_false(p.is_dashing(), "no second dash before landing")
	Input.action_release("p1_forward")


func test_one_metre_drop_reach() -> void:
	assert_false(await _can_cross(9.6, 1.0), "9.6 m with a 1 m drop is out of reach alone")
