extends "res://tests/support/test_case.gd"
## Drawing nodes: state is the single source of truth for motion and collision.

const Sim = preload("res://tests/support/sim.gd")


func test_colored_drawing_never_moves_until_woken() -> void:
	var sim := Sim.new(self)
	sim.build()
	var cat := sim.drawing("caterpillar_1")
	assert_true(cat.shape.disabled, "outline has no collision")
	cat.color()
	assert_false(cat.shape.disabled, "colored is solid")
	await sim.step(120)
	assert_near(cat.motion.progress(), 0.0, 0.0001)
	cat.toot()
	await sim.step(30)
	assert_true(cat.motion.progress() > 0.2, "awake: it moves")


func test_fade_with_a_rider_does_not_launch_them() -> void:
	var sim := Sim.new(self)
	sim.build()
	var bird := sim.drawing("bird")
	var ollie := sim.player("p2")
	bird.color()
	ollie.teleport(bird.low + Vector3(0, 0.3, 0))
	await sim.step(10)
	bird.toot()
	assert_true(await sim.wait_until(func(): return bird.motion.progress() >= 0.5, 400))
	var rise_speed: float = (bird.high.y - bird.low.y) / bird.motion.extend_time
	var y_before := ollie.global_position.y
	bird.fade()
	await sim.step(2)
	assert_true(bird.shape.disabled)
	assert_true(ollie.velocity.y <= rise_speed + 0.5,
		"keeps at most the bird's own rising speed, not launched (vy = %.2f)" % ollie.velocity.y)
	assert_near(ollie.global_position.y, y_before, 0.5, "not teleported with the bird")
	await sim.step(30)
	assert_true(ollie.velocity.y < 0.0, "then falls")
