extends "res://tests/support/test_case.gd"
## Self-check: must PASS (proves the runner doesn't fail everything).

func test_passes() -> void:
	assert_eq(1 + 1, 2)
	await get_tree().physics_frame
	assert_true(true, "an assertion after an await still counts")
