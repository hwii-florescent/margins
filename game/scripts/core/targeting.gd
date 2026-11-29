extends RefCounted
## Tool aim assist. Candidates are {target, position: Vector3, valid: bool}.
## 1) best target in a forward cone, 2) else the drawing you're standing on, 3) else the nearest one close by.

const RANGE := 9.0
const MAX_SIDE_ANGLE := deg_to_rad(50.0)
const MAX_UP_DOWN_ANGLE := deg_to_rad(80.0)
const OVERHEAD_RADIUS := 1.0
const NEARBY_RANGE := 4.0


static func pick(origin: Vector3, facing: Vector3, candidates: Array, standing_on = null) -> Variant:
	var flat_facing := Vector3(facing.x, 0.0, facing.z).normalized()
	var best = null
	var best_score := INF
	for c in candidates:
		if not c["valid"] or c["target"] == standing_on:
			continue
		var to: Vector3 = c["position"] - origin
		var distance := to.length()
		if distance > RANGE:
			continue
		var flat := Vector3(to.x, 0.0, to.z)
		var flat_distance := flat.length()
		var side_angle := 0.0
		var in_cone := flat_distance < OVERHEAD_RADIUS  # straight above or below
		if not in_cone:
			side_angle = flat_facing.angle_to(flat.normalized())
			var up_down_angle := atan2(absf(to.y), flat_distance)
			in_cone = side_angle <= MAX_SIDE_ANGLE and up_down_angle <= MAX_UP_DOWN_ANGLE
		if in_cone:
			var score := distance + side_angle * 4.0
			if score < best_score:
				best_score = score
				best = c["target"]
	if best != null:
		return best

	if standing_on != null:
		for c in candidates:
			if c["valid"] and c["target"] == standing_on:
				return standing_on

	var nearest = null
	var nearest_distance := NEARBY_RANGE
	for c in candidates:
		if not c["valid"]:
			continue
		var d: float = (c["position"] - origin).length()
		if d <= nearest_distance:
			nearest_distance = d
			nearest = c["target"]
	return nearest
