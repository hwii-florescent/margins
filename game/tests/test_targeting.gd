extends "res://tests/support/test_case.gd"

const Targeting = preload("res://scripts/core/targeting.gd")

const FORWARD := Vector3(0, 0, -1)


func _c(name: String, position: Vector3, valid := true) -> Dictionary:
	return {"target": name, "position": position, "valid": valid}


func test_picks_the_target_in_front() -> void:
	var picked = Targeting.pick(Vector3.ZERO, FORWARD, [_c("ahead", Vector3(0, 0, -5)), _c("behind", Vector3(0, 0, 3))])
	assert_eq(picked, "ahead")


func test_ignores_invalid_behind_and_out_of_range() -> void:
	var candidates := [
		_c("invalid", Vector3(0, 0, -3), false),
		_c("behind", Vector3(0, 0, 6)),  # beyond the 4 m nearby fallback
		_c("too_far", Vector3(0, 0, -20)),
	]
	assert_eq(Targeting.pick(Vector3.ZERO, FORWARD, candidates), null)


func test_prefers_the_better_aimed_target() -> void:
	var candidates := [_c("off_to_side", Vector3(3, 0, -3)), _c("straight", Vector3(0, 0, -5))]
	assert_eq(Targeting.pick(Vector3.ZERO, FORWARD, candidates), "straight")


func test_overhead_cloud_is_targetable() -> void:
	assert_eq(Targeting.pick(Vector3.ZERO, FORWARD, [_c("cloud", Vector3(0.3, 5, -0.4))]), "cloud")


func test_steep_target_below_ledge_is_targetable() -> void:
	# Wren on a 6 m ledge recolouring a faded bird 2 m out and 6 m down.
	assert_eq(Targeting.pick(Vector3.ZERO, FORWARD, [_c("bird", Vector3(0, -6, -2))]), "bird")


func test_standing_on_target_is_only_a_fallback() -> void:
	var under_feet := _c("bridge_under_me", Vector3(0, -0.5, 0.2))
	var next := _c("next_bridge", Vector3(0, 0, -6))
	assert_eq(Targeting.pick(Vector3.ZERO, FORWARD, [under_feet, next], "bridge_under_me"), "next_bridge",
		"a target ahead beats the one under your feet")
	assert_eq(Targeting.pick(Vector3.ZERO, FORWARD, [under_feet], "bridge_under_me"), "bridge_under_me",
		"with nothing ahead, the ridden drawing is picked (bird room)")


func test_nearby_fallback_in_any_direction() -> void:
	assert_eq(Targeting.pick(Vector3.ZERO, FORWARD, [_c("just_behind", Vector3(0, 0, 2))]), "just_behind")
