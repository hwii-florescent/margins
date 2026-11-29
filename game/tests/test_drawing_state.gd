extends "res://tests/support/test_case.gd"

const DrawingState = preload("res://scripts/core/drawing_state.gd")


func test_starts_as_outline_and_kazoo_does_nothing() -> void:
	var d := DrawingState.new()
	assert_eq(d.state, DrawingState.State.OUTLINE)
	assert_false(d.toot(), "toot on an outline must be ignored")
	assert_eq(d.state, DrawingState.State.OUTLINE)
	assert_false(d.is_solid())
	assert_false(d.is_moving())


func test_color_then_wake_freeze_wake() -> void:
	var d := DrawingState.new()
	assert_true(d.color())
	assert_eq(d.state, DrawingState.State.COLORED)
	assert_true(d.is_solid(), "colored drawings are real")
	assert_false(d.is_moving(), "asleep drawings never move")
	assert_true(d.toot())
	assert_eq(d.state, DrawingState.State.AWAKE)
	assert_true(d.is_moving())
	assert_true(d.toot())
	assert_eq(d.state, DrawingState.State.FROZEN)
	assert_true(d.is_solid())
	assert_false(d.is_moving())
	assert_true(d.toot())
	assert_eq(d.state, DrawingState.State.AWAKE)


func test_color_only_works_on_outlines() -> void:
	var d := DrawingState.new()
	d.color()
	d.toot()
	assert_false(d.color(), "coloring an already-colored drawing does nothing")
	assert_eq(d.state, DrawingState.State.AWAKE)


func test_fade_returns_to_outline_from_any_state() -> void:
	for steps in [1, 2, 3]:
		var d := DrawingState.new()
		d.color()
		for i in steps - 1:
			d.toot()
		d.fade()
		assert_eq(d.state, DrawingState.State.OUTLINE, "after %d steps" % steps)
		assert_false(d.is_solid())
