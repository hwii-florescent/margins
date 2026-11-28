extends RefCounted
## Chapter 1 as data. Progress runs along −Z. Rooms 1–2 are at ground level (top y = 0);
## rooms 3–4 sit on a plateau (top y = 6) reachable only by the bird.
## Tuning lives here and in player.gd; docs/08-prototype.md copies these values.

const GAP := 8.0                 ## every lava gap: ≥ 1.5 × the longest solo jump + glide (~5 m)
const OVERHANG := 1.0            ## a fully stretched caterpillar rests this far onto the far side
const TAIL_INSET := 0.5          ## a caterpillar's tail sits this far before the near edge
const PLATEAU := 6.0
const FLOWER_HEIGHTS := [0.9, 1.8, 2.7, 3.6]
const LANE := 0.6                ## Wren walks at x = −0.6, Ollie at x = +0.6


static func chapter_one() -> Dictionary:
	var caterpillar_length := TAIL_INSET + GAP + OVERHANG
	return {
		"platforms": [
			# center, size
			{"center": Vector3(0, -1, -2), "size": Vector3(10, 2, 12)},             # start: z +4 .. -8
			{"center": Vector3(0, -1, -23), "size": Vector3(10, 2, 14)},            # room 2 floor: z -16 .. -30
			{"center": Vector3(0, 2, -33), "size": Vector3(10, 8, 6)},              # plateau B: z -30 .. -36
			{"center": Vector3(0, 2, -45.5), "size": Vector3(10, 8, 3)},            # plateau C: z -44 .. -47
			{"center": Vector3(0, 2, -56.5), "size": Vector3(10, 8, 3)},            # plateau D: z -55 .. -58
			{"center": Vector3(0, 2, -76), "size": Vector3(10, 8, 20)},             # plateau E: z -66 .. -86
			{"center": Vector3(0, 8.25, -84), "size": Vector3(10, 4.5, 4)},         # goal ledge: top y 10.5
		],
		"lava": [
			{"center": Vector3(0, -3.25, -12), "size": Vector3(10, 5.5, GAP)},      # gap 1 (room 1)
			{"center": Vector3(0, 1.5, -40), "size": Vector3(10, 7, GAP)},          # gap 2 (room 3)
			{"center": Vector3(0, 1.5, -51), "size": Vector3(10, 7, GAP)},          # gap 3 (room 3)
			{"center": Vector3(0, 1.5, -62), "size": Vector3(10, 7, GAP)},          # gap 4 (room 3)
		],
		"checkpoints": [
			# index 0 is the start (no zone)
			{"zone": null, "spawn_z": 2.0, "y": 0.0},
			{"zone": {"center": Vector3(0, 2, -23.5), "size": Vector3(10, 4, 13)}, "spawn_z": -19.0, "y": 0.0},
			{"zone": {"center": Vector3(0, 8, -33), "size": Vector3(10, 4, 6)}, "spawn_z": -32.5, "y": PLATEAU},
			{"zone": {"center": Vector3(0, 8, -45.5), "size": Vector3(10, 4, 3)}, "spawn_z": -45.6, "y": PLATEAU},
			{"zone": {"center": Vector3(0, 8, -56.5), "size": Vector3(10, 4, 3)}, "spawn_z": -56.6, "y": PLATEAU},
			{"zone": {"center": Vector3(0, 9, -76), "size": Vector3(10, 6, 20)}, "spawn_z": -68.0, "y": PLATEAU},
		],
		"goal": {"center": Vector3(0, 12.25, -84.25), "size": Vector3(10, 3.5, 3.5)},
		"caterpillars": [
			{"name": "caterpillar_1", "tail": Vector3(0, 0, -8 + TAIL_INSET), "length": caterpillar_length},
			{"name": "caterpillar_2", "tail": Vector3(0, PLATEAU, -36 + TAIL_INSET), "length": caterpillar_length},
			{"name": "caterpillar_3", "tail": Vector3(0, PLATEAU, -47 + TAIL_INSET), "length": caterpillar_length},
			{"name": "caterpillar_4", "tail": Vector3(0, PLATEAU, -58 + TAIL_INSET), "length": caterpillar_length},
		],
		"bird": {"name": "bird", "low": Vector3(0, 0.2, -28.6), "high": Vector3(0, PLATEAU, -28.6)},
		"cloud": {"name": "cloud", "position": Vector3(0, PLATEAU + 6.5, -77),
			"flowers": [-74.0, -76.0, -78.0, -80.0]},
		# room start checkpoints, used by tests and the screenshot tour
		"room_checkpoint": {1: 0, 2: 1, 3: 2, 4: 5},
	}
