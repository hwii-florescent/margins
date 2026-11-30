extends "res://tests/support/test_case.gd"
## Hopscotch race played with simulated controller input: hop every square in order to win;
## a careless long hop skips a square and sends you back to the start.

const Sim = preload("res://tests/support/sim.gd")
const Registry = preload("res://scripts/chapters/registry.gd")
const Scoreboard = preload("res://scripts/core/scoreboard.gd")
const SCRATCH := "user://test_scoreboard_hopscotch.json"

var sim
var course: Node3D


func _start() -> void:
	Scoreboard.path = SCRATCH
	if FileAccess.file_exists(SCRATCH):
		DirAccess.remove_absolute(SCRATCH)
	sim = Sim.new(self)
	sim.level = own(Registry.build("duel_hopscotch"))
	course = sim.level.get_node("Course")
	await sim.step(5)


func _end() -> void:
	if FileAccess.file_exists(SCRATCH):
		DirAccess.remove_absolute(SCRATCH)
	Scoreboard.path = Scoreboard.DEFAULT_PATH


## One controlled hop onto square k: run and jump, let go of the stick over the square, land.
func _hop(id: String, k: int) -> void:
	var p: CharacterBody3D = sim.player(id)
	var target_z: float = course.square_center(id, k).z
	if k == 1:
		await sim.walk_until([id], "forward", func(_id): return p.global_position.z <= -0.3)
	Input.action_press(id + "_forward")
	Input.action_press(id + "_jump")
	await sim.step(4)
	Input.action_release(id + "_jump")
	await sim.wait_until(func(): return p.global_position.z <= target_z + 0.4, 90)
	Input.action_release(id + "_forward")
	await sim.wait_until(func(): return p.is_on_floor(), 90)
	await sim.step(4)


func test_full_race_with_inputs_only() -> void:
	await _start()
	for k in range(1, 4):
		await _hop("p2", k)
	assert_eq(course.rules.progress["p2"], 3, "Ollie hops 1-3")
	for k in range(1, course.COUNT + 1):
		await _hop("p1", k)
		if k < course.COUNT:
			assert_eq(course.rules.progress["p1"], k, "Wren on square %d" % k)
	assert_true(sim.level.game_state.completed, "Wren reaches the end first")
	assert_eq(course.rules.winner, "p1")
	assert_eq(sim.level.result_text, "WREN wins!\nWREN 1 vs. OLLIE 0")
	_end()


func test_long_hop_skips_a_square_and_sends_you_back() -> void:
	await _start()
	await _hop("p2", 1)
	var p: CharacterBody3D = sim.player("p2")
	# Back up to the rear edge of square 1, then a full-speed gliding leap.
	await sim.walk_until(["p2"], "back", func(_id): return p.global_position.z >= course.square_center("p2", 1).z + 0.25)
	await sim.step(10)
	assert_eq(course.square_under(p), 1, "still on square 1, at its back edge")
	Input.action_press("p2_forward")
	await sim.wait_until(func(): return p.global_position.z <= course.square_center("p2", 1).z - 0.75, 60)
	Input.action_press("p2_jump")
	var skipped: bool = await sim.wait_until(func(): return course.rules.progress["p2"] == 0, 120)
	Input.action_release("p2_forward")
	Input.action_release("p2_jump")
	await sim.step(5)
	assert_true(skipped, "landing on square 3 skips square 2")
	assert_true(p.global_position.z > 1.0, "sent back to the start")
	assert_false(sim.level.game_state.completed)
	_end()


func test_net_state_round_trips() -> void:
	await _start()
	course.net_set({"progress": {"p1": 2, "p2": 5}, "winner": ""})
	assert_eq(course.net_get()["progress"], {"p1": 2, "p2": 5})
	assert_true(course.is_in_group("net_sync"))
	_end()
