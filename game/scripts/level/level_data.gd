extends RefCounted
## Chapter 1 as data. Progress runs along −Z. Rooms 1–2 are at ground level (top y = 0);
## rooms 3–4 sit on a plateau (top y = 6) reachable only by the bird. Room 4's flower stairs climb
## to the high ledge (top y = 10.5) where room 5 (Protect), the crayon rocket set piece and the
## Scribble Beast arena follow; the goal sits behind the arena gate.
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
const HIGH := PLATEAU + GOAL_HEIGHT  ## top of the ledge, room 5, the rocket pad and the arena
const ROOM5_DEPTH := 18.0
const LAMP_AHEAD_OF_TAIL := 6.0  ## room 5's lamp stands this far before the caterpillar's tail
const LAMP_SIDE := 2.5           ## and this far right of center (clear of both lanes)
const ERASER_SIDE := 4.2         ## Eraser burrows sit in the room's entrance corners
const PAD_DEPTH := 8.0
const ROCKET_DECK := Vector3(3.2, 0.3, 5.0)
const ROCKET_LEG := 26.0         ## flight distance from one ring to the next
const RING_RISE := [4.0, 7.0, 4.0]
const ARENA := 18.0              ## the arena is ARENA x ARENA
const ARENA_LAMP := Vector2(2.5, 6.0)   ## front lamps: ±x, this far past the arena's near edge
const BACK_LAMP := Vector2(6.0, 12.0)   ## back lamps: ±x, this far past the near edge
const BEAST_DEPTH := 9.0         ## the beast sits in the arena's middle
const NIGHTLIGHT_DEPTH := 15.0
const NIGHTLIGHT_SIZE := 2.0
const GOAL_PLATFORM_DEPTH := 6.0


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
	var ledge_far := z - ROOM4_DEPTH
	var ledge_near := ledge_far + GOAL_DEPTH
	platforms.append({"center": Vector3(0, PLATEAU + GOAL_HEIGHT / 2.0, (ledge_near + ledge_far) / 2.0),
		"size": Vector3(WIDTH, GOAL_HEIGHT, GOAL_DEPTH)})
	# room 5 (Protect): a long floor, then gap 5 with caterpillar_5, then the rocket pad
	z = ledge_far
	platforms.append(_platform(z, ROOM5_DEPTH, HIGH, 8.0))
	z -= ROOM5_DEPTH
	gaps.append({"near": z, "far": z - GAP, "floor": HIGH, "caterpillar": "caterpillar_5"})
	var room5_near := ledge_far
	var gap5: Dictionary = gaps[-1]
	z -= GAP
	var pad_near := z
	platforms.append(_platform(z, PAD_DEPTH, HIGH, 8.0))
	z -= PAD_DEPTH
	var deck_start := Vector3(0, HIGH, z - ROCKET_DECK.z / 2.0)
	var path := [deck_start]
	for i in RING_RISE.size():
		path.append(deck_start + Vector3(0, RING_RISE[i], -ROCKET_LEG * (i + 1)))
	var landing := deck_start + Vector3(0, 0, -ROCKET_LEG * (RING_RISE.size() + 1))
	path.append(landing)
	var arena_near := landing.z - ROCKET_DECK.z / 2.0
	platforms.append({"center": Vector3(0, HIGH - 4.0, arena_near - ARENA / 2.0), "size": Vector3(ARENA, 8.0, ARENA)})
	var arena_far := arena_near - ARENA
	platforms.append(_platform(arena_far, GOAL_PLATFORM_DEPTH, HIGH, 8.0))
	var goal_far := arena_far - GOAL_PLATFORM_DEPTH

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
	checkpoints.append(_checkpoint(room4_start, ledge_far, PLATEAU, room4_start - 2.0, 6.0))
	checkpoints.append(_checkpoint(room5_near, gap5["near"], HIGH, room5_near - 2.0))
	checkpoints.append(_checkpoint(pad_near, pad_near - PAD_DEPTH, HIGH, pad_near - OVERHANG - 1.1))
	checkpoints.append(_checkpoint(arena_near, arena_far, HIGH, arena_near - 2.0))

	var flower_zs := []
	for i in FLOWER_HEIGHTS.size():
		flower_zs.append(ledge_near + 2.0 + FLOWER_SPACING * (FLOWER_HEIGHTS.size() - 1 - i))
	var cloud_z: float = (flower_zs[0] + flower_zs[-1]) / 2.0

	return {
		"platforms": platforms,
		"gaps": gaps,
		"lava": lava,
		"checkpoints": checkpoints,
		"goal": {"center": Vector3(0, HIGH + 1.75, goal_far + GOAL_PLATFORM_DEPTH / 2.0), "size": Vector3(WIDTH, 3.5, GOAL_PLATFORM_DEPTH - 1.0)},
		"goal_z": goal_far + GOAL_PLATFORM_DEPTH / 2.0,
		"ledge_z": ledge_far + 1.5,
		"caterpillars": caterpillars,
		"bird": {"name": "bird", "low": Vector3(0, 0.2, plateau_edge + 1.4), "high": Vector3(0, PLATEAU, plateau_edge + 1.4)},
		"plateau_edge": plateau_edge,
		"cloud": {"name": "cloud", "position": Vector3(0, PLATEAU + 6.5, cloud_z), "flowers": flower_zs},
		# room start checkpoints, used by tests and the screenshot tour
		"room_checkpoint": {1: 0, 2: 1, 3: 2, 4: 5, 5: 6, 6: 7, 7: 8},
		"room5": {
			"lamp": {"name": "lamp_1", "base": Vector3(LAMP_SIDE, HIGH, gap5["near"] + TAIL_INSET + LAMP_AHEAD_OF_TAIL)},
			"erasers": [Vector3(-ERASER_SIDE, HIGH, room5_near - 1.5), Vector3(ERASER_SIDE, HIGH, room5_near - 1.5)],
			# x/z rectangle the Erasers stay in: Rect2(min x, min z, size x, size z)
			"bounds": Rect2(-WIDTH / 2.0 + 0.4, gap5["near"] + 0.6, WIDTH - 0.8, ROOM5_DEPTH - 1.2),
		},
		"rocket": {"path": path, "deck": ROCKET_DECK},
		"arena": {
			"near": arena_near,
			"beast": Vector3(0, HIGH, arena_near - BEAST_DEPTH),
			"lamps": [Vector3(-ARENA_LAMP.x, HIGH, arena_near - ARENA_LAMP.y), Vector3(ARENA_LAMP.x, HIGH, arena_near - ARENA_LAMP.y),
				Vector3(-BACK_LAMP.x, HIGH, arena_near - BACK_LAMP.y), Vector3(BACK_LAMP.x, HIGH, arena_near - BACK_LAMP.y)],
			"nightlight": Vector3(0, HIGH, arena_near - NIGHTLIGHT_DEPTH),
			"gate": {"center": Vector3(0, HIGH + 4.0, arena_far), "size": Vector3(ARENA + 10.0, 8.0, 0.6)},
		},
	}


## A platform whose near edge is at z = `near_z`, `depth` long, top at `top_y`, `height` thick.
static func _platform(near_z: float, depth: float, top_y: float, height: float) -> Dictionary:
	return {"center": Vector3(0, top_y - height / 2.0, near_z - depth / 2.0), "size": Vector3(WIDTH, height, depth)}


static func _checkpoint(near_z: float, far_z: float, floor_y: float, spawn_z: float, zone_height := 4.0) -> Dictionary:
	return {"zone": {"center": Vector3(0, floor_y + zone_height / 2.0, (near_z + far_z) / 2.0),
		"size": Vector3(WIDTH, zone_height, near_z - far_z)}, "spawn_z": spawn_z, "y": floor_y}
