extends RefCounted
## Chapter 1 as data. Progress runs along −Z. Rooms 1–2 are at ground level (top y = 0);
## rooms 3–4 sit on a plateau (top y = 6) reachable only by the bird.
## Every position is computed from the tuning constants below, so changing a gap or a platform
## moves everything after it. Tuning lives here and in player.gd; docs/08-prototype.md copies it.

const GAP := 10.0               ## every lava gap: wider than the best solo jump + glide, even off a drawing
const TAIL_INSET := 1.7         ## a caterpillar's tail sits this far before the near edge, so curled up it stays on the ledge
const OVERHANG := 1.0           ## a fully stretched caterpillar rests this far onto the far side
const PLATEAU := 6.0
const FLOWER_HEIGHTS := [0.9, 1.8, 2.7, 3.6]
const LANE := 0.6               ## Wren walks at x = −0.6, Ollie at x = +0.6
const WIDTH := 10.0             ## platform width (x)

const START_DEPTH := 12.0       ## start platform: z +4 .. −8
const ROOM2_DEPTH := 14.0       ## floor below the plateau, where the bird waits
const PLATEAU_START_DEPTH := 6.0
const STEP_DEPTH := 5.0         ## the two platforms between room 3's gaps
const ROOM4_DEPTH := 20.0
const GOAL_DEPTH := 4.0
const GOAL_HEIGHT := 4.5
const FLOWER_SPACING := 2.0


static func caterpillar_length() -> float:
	return TAIL_INSET + GAP + OVERHANG


static func chapter_one() -> Dictionary:
	var platforms := []
	var gaps := []
	var z := 4.0
	# start platform, then gap 1, then the room 2 floor
	platforms.append(_platform(z, START_DEPTH, 0.0, 2.0))
	z -= START_DEPTH
	gaps.append({"near": z, "far": z - GAP, "floor": 0.0, "caterpillar": "caterpillar_1"})
	z -= GAP
	var room2_far := z
	platforms.append(_platform(z, ROOM2_DEPTH, 0.0, 2.0))
	z -= ROOM2_DEPTH
	var plateau_edge := z
	# plateau: start, then three gaps with two step platforms between them, then room 4
	var plateau_depths := [PLATEAU_START_DEPTH, STEP_DEPTH, STEP_DEPTH]
	for i in 3:
		platforms.append(_platform(z, plateau_depths[i], PLATEAU, 8.0))
		z -= plateau_depths[i]
		gaps.append({"near": z, "far": z - GAP, "floor": PLATEAU, "caterpillar": "caterpillar_%d" % (i + 2)})
		z -= GAP
	var room4_start := z
	platforms.append(_platform(z, ROOM4_DEPTH, PLATEAU, 8.0))
	var goal_far := z - ROOM4_DEPTH
	var goal_near := goal_far + GOAL_DEPTH
	platforms.append({"center": Vector3(0, PLATEAU + GOAL_HEIGHT / 2.0, (goal_near + goal_far) / 2.0),
		"size": Vector3(WIDTH, GOAL_HEIGHT, GOAL_DEPTH)})

	var lava := []
	var caterpillars := []
	for gap in gaps:
		var floor_y: float = gap["floor"]
		var bottom := -6.0 if floor_y == 0.0 else -2.0
		var top := floor_y - 0.5 if floor_y == 0.0 else floor_y - 1.0
		lava.append({"center": Vector3(0, (top + bottom) / 2.0, gap["near"] - GAP / 2.0), "size": Vector3(WIDTH, top - bottom, GAP)})
		caterpillars.append({"name": gap["caterpillar"], "tail": Vector3(0, floor_y, gap["near"] + TAIL_INSET),
			"length": caterpillar_length()})

	# checkpoints: index 0 is the start (no zone); spawns sit in free space on each platform
	var checkpoints := [{"zone": null, "spawn_z": 2.0, "y": 0.0}]
	checkpoints.append(_checkpoint(gaps[0]["far"], room2_far - ROOM2_DEPTH, 0.0, gaps[0]["far"] - 3.0))
	checkpoints.append(_checkpoint(plateau_edge, gaps[1]["near"], PLATEAU, plateau_edge - 3.5))
	for i in [1, 2]:
		# between a bridge's head (1 m onto the platform) and the next caterpillar's tail
		var spawn_z: float = gaps[i]["far"] - OVERHANG - 1.1
		checkpoints.append(_checkpoint(gaps[i]["far"], gaps[i + 1]["near"], PLATEAU, spawn_z))
	checkpoints.append(_checkpoint(room4_start, goal_far, PLATEAU, room4_start - 2.0, 6.0))

	var flower_zs := []
	for i in FLOWER_HEIGHTS.size():
		flower_zs.append(goal_near + 2.0 + FLOWER_SPACING * (FLOWER_HEIGHTS.size() - 1 - i))
	var cloud_z: float = (flower_zs[0] + flower_zs[-1]) / 2.0

	return {
		"platforms": platforms,
		"gaps": gaps,
		"lava": lava,
		"checkpoints": checkpoints,
		"goal": {"center": Vector3(0, PLATEAU + GOAL_HEIGHT + 1.75, goal_far + 1.75), "size": Vector3(WIDTH, 3.5, 3.5)},
		"goal_z": goal_far + 1.5,
		"caterpillars": caterpillars,
		"bird": {"name": "bird", "low": Vector3(0, 0.2, plateau_edge + 1.4), "high": Vector3(0, PLATEAU, plateau_edge + 1.4)},
		"plateau_edge": plateau_edge,
		"cloud": {"name": "cloud", "position": Vector3(0, PLATEAU + 6.5, cloud_z), "flowers": flower_zs},
		# room start checkpoints, used by tests and the screenshot tour
		"room_checkpoint": {1: 0, 2: 1, 3: 2, 4: 5},
	}


## A platform whose near edge is at z = `near_z`, `depth` long, top at `top_y`, `height` thick.
static func _platform(near_z: float, depth: float, top_y: float, height: float) -> Dictionary:
	return {"center": Vector3(0, top_y - height / 2.0, near_z - depth / 2.0), "size": Vector3(WIDTH, height, depth)}


static func _checkpoint(near_z: float, far_z: float, floor_y: float, spawn_z: float, zone_height := 4.0) -> Dictionary:
	return {"zone": {"center": Vector3(0, floor_y + zone_height / 2.0, (near_z + far_z) / 2.0),
		"size": Vector3(WIDTH, zone_height, near_z - far_z)}, "spawn_z": spawn_z, "y": floor_y}
