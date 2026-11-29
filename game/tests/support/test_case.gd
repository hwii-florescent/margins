extends Node
## Base class for test files. Extend with `extends "res://tests/support/test_case.gd"`
## and write `test_*` methods; they may `await`.

var assert_count := 0
var failures: Array[String] = []
var _owned: Array[Node] = []


func reset_for_test() -> void:
	assert_count = 0
	failures.clear()


func assert_true(condition: bool, message := "") -> void:
	assert_count += 1
	if not condition:
		_fail("expected true. " + message)


func assert_false(condition: bool, message := "") -> void:
	assert_count += 1
	if condition:
		_fail("expected false. " + message)


func assert_eq(actual, expected, message := "") -> void:
	assert_count += 1
	var both_numbers := typeof(actual) in [TYPE_INT, TYPE_FLOAT] and typeof(expected) in [TYPE_INT, TYPE_FLOAT]
	if not both_numbers and typeof(actual) != typeof(expected):
		_fail("type mismatch: got %s (%s), expected %s (%s). %s" % [actual, type_string(typeof(actual)), expected, type_string(typeof(expected)), message])
	elif actual != expected:
		_fail("got %s, expected %s. %s" % [actual, expected, message])


func assert_near(actual: float, expected: float, tolerance: float, message := "") -> void:
	assert_count += 1
	if absf(actual - expected) > tolerance:
		_fail("got %.4f, expected %.4f ± %.4f. %s" % [actual, expected, tolerance, message])


func _fail(message: String) -> void:
	failures.append(message)
	print("    FAIL: " + message)


## Adds a node under this test so it is freed (immediately, not queued) after the test.
func own(node: Node) -> Node:
	add_child(node)
	_owned.append(node)
	return node


func wait_physics_frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame


## Called by the runner after every test: frees owned nodes and releases every input action.
func cleanup() -> void:
	for node in _owned:
		if is_instance_valid(node):
			node.free()
	_owned.clear()
	for action in InputMap.get_actions():
		Input.action_release(action)
