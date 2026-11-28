extends "res://tests/support/test_case.gd"
## Self-check: a failed assertion must FAIL the file.

func test_fails() -> void:
	assert_eq(1 + 1, 3)
