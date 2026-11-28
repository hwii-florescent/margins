extends "res://tests/support/test_case.gd"
## Self-check: a runtime error must FAIL the file, even before any assertion.

func test_crashes() -> void:
	var missing: Node = null
	missing.get_name()
	assert_true(true)
