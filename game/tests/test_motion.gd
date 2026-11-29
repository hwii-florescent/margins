extends "res://tests/support/test_case.gd"

const Motion = preload("res://scripts/core/motion.gd")


func test_progress_follows_extend_dwell_retract_dwell() -> void:
	var m := Motion.new(2.0, 1.0, 2.0, 0.5)
	assert_near(m.period(), 5.5, 0.0001)
	assert_near(m.progress(), 0.0, 0.0001, "starts curled")
	m.advance(1.0)
	assert_near(m.progress(), 0.5, 0.0001, "halfway through extending")
	m.advance(1.5)
	assert_near(m.progress(), 1.0, 0.0001, "holds full length during the dwell")
	m.advance(1.5)
	assert_near(m.progress(), 0.5, 0.0001, "halfway through retracting")
	m.advance(1.25)
	assert_near(m.progress(), 0.0, 0.0001, "curled dwell")
	m.advance(0.5)
	assert_near(m.progress(), 0.125, 0.0001, "wraps into the next cycle")


func test_small_fixed_steps_match_one_big_step() -> void:
	var a := Motion.new(1.6, 1.2, 1.6, 0.6)
	var b := Motion.new(1.6, 1.2, 1.6, 0.6)
	for i in 120:
		a.advance(1.0 / 60.0)
	b.advance(2.0)
	assert_near(a.progress(), b.progress(), 0.001)


func test_reset_curls_up() -> void:
	var m := Motion.new(1.0, 1.0, 1.0, 1.0)
	m.advance(1.5)
	m.reset()
	assert_near(m.progress(), 0.0, 0.0001)


func test_start_resting_waits_before_moving() -> void:
	var m := Motion.new(3.0, 1.5, 3.0, 1.5)
	m.start_resting()
	assert_near(m.progress(), 0.0, 0.0001)
	m.advance(1.4)
	assert_near(m.progress(), 0.0, 0.0001, "still resting")
	m.advance(0.1 + 1.5)
	assert_near(m.progress(), 0.5, 0.0001, "then rises")
	m.advance(2.0)
	m.reset()
	assert_near(m.time, m.start_time, 0.0001, "reset returns to the resting start")
