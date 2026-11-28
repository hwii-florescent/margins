extends "res://tests/support/test_case.gd"
## Self-check: a test that never finishes must FAIL (timeout).

func test_hangs() -> void:
	while true:
		await get_tree().process_frame
	assert_true(true)
