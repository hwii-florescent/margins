extends "res://tests/support/test_case.gd"

const CrayonRules = preload("res://scripts/core/crayon_rules.gd")
const DrawingState = preload("res://scripts/core/drawing_state.gd")


func test_third_drawing_fades_the_oldest() -> void:
	var rules := CrayonRules.new()
	var a := DrawingState.new()
	var b := DrawingState.new()
	var c := DrawingState.new()
	assert_eq(rules.color(a), null)
	assert_eq(rules.color(b), null)
	assert_eq(rules.color(c), a, "a was colored first, so it fades")
	assert_eq(a.state, DrawingState.State.OUTLINE)
	assert_eq(rules.colored, [b, c])
	assert_eq(rules.count(), 2)


func test_recoloring_a_colored_drawing_evicts_nothing() -> void:
	var rules := CrayonRules.new()
	var a := DrawingState.new()
	var b := DrawingState.new()
	rules.color(a)
	rules.color(b)
	assert_eq(rules.color(b), null)
	assert_eq(rules.colored, [a, b])
	assert_eq(a.state, DrawingState.State.COLORED)


func test_colored_drawing_is_colored() -> void:
	var rules := CrayonRules.new()
	var a := DrawingState.new()
	rules.color(a)
	assert_true(a.is_solid())
