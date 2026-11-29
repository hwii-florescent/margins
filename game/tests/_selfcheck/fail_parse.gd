extends "res://tests/support/test_case.gd"
## Self-check: a file that doesn't parse must FAIL.

func test_broken() -> void
	assert_true(true)
