extends RefCounted
## Chapter 2 · The Cardboard Kingdom: Tape Gun (Wren) + Scissors (Ollie). Progress runs along -Z.
## Room 1 flap bridge · room 2 counterweight lift · room 3 zipline relay · room 4 castle climb
## (tape bridge, then a cut ramp up the tower to the goal). All positions live in layout(); tests read it.

const LevelBuilder = preload("res://scripts/level/level_builder.gd")
const Parts = preload("res://scripts/chapters/ch2/parts.gd")
const Anchor = preload("res://scripts/chapters/ch2/anchor.gd")
const CutLine = preload("res://scripts/chapters/ch2/cut_line.gd")
const Flap = preload("res://scripts/chapters/ch2/flap.gd")
const Lift = preload("res://scripts/chapters/ch2/lift.gd")
const Crate = preload("res://scripts/chapters/ch2/crate.gd")
const TapeGun = preload("res://scripts/chapters/ch2/tape_gun.gd")
const Scissors = preload("res://scripts/chapters/ch2/scissors.gd")

const WIDTH := 10.0
const DOOR_WIDTH := 3.0
const DOOR_HEIGHT := 3.2
const WALL_HEIGHT := 4.0


static func layout() -> Dictionary:
	return {
		# near z, far z, top y. Gaps between them are 8 m at the same height (room 1, room 4) or 14 m with a 3.5 m
		# drop (relay): both beyond one player's best reach alone, so the flap, the tape and the ziplines are needed.
		"platforms": [[4.0, -8.0, 0.0], [-16.0, -40.0, 0.0], [-40.0, -52.0, 6.0], [-66.0, -76.0, 2.5],
			[-90.0, -96.0, -1.0], [-104.0, -124.0, -1.0]],
		"flap_bridge": {"hinge": Vector3(0, 0, -8.0), "length": 8.6, "far_anchor": Vector3(0, 0, -16.6)},
		"lift": {"low": Vector3(-3.0, 0.0, -38.4), "high": Vector3(-3.0, 5.8, -38.4)},
		"crate": {"hang": Vector3(3.0, 4.6, -26.5), "floor": 0.0, "cut": Vector3(3.0, 5.6, -26.5)},
		"tower_anchor": Vector3(2.5, 10.0, -43.0),
		"doors": [{"z": -46.0, "y": 6.0}, {"z": -69.0, "y": 2.5}],
		# each zipline starts just past its ledge, its trolley flush with the floor, hanging over the gap
		"ziplines": [[Vector3(0, 6.25, -53.0), Vector3(0, 3.0, -68.0)], [Vector3(0, 2.75, -77.0), Vector3(0, -0.5, -92.5)]],
		"bridge_anchors": [Vector3(0, -1.0, -95.3), Vector3(0, -1.0, -104.7)],
		"tower": {"near": -114.0, "far": -124.0, "top": 2.0},
		"ramp": {"hinge": Vector3(0, 2.0, -114.0), "length": 6.6},
		# zone: [near z, far z] on floor y; index 0 is the start (no zone)
		"checkpoints": [{"y": 0.0, "spawn_z": 2.0}, {"y": 0.0, "spawn_z": -19.0, "zone": [-16.0, -30.0]},
			{"y": 6.0, "spawn_z": -48.5, "zone": [-47.0, -52.0]}, {"y": 2.5, "spawn_z": -71.0, "zone": [-70.0, -76.0]},
			{"y": -1.0, "spawn_z": -92.0, "zone": [-90.0, -96.0]}, {"y": -1.0, "spawn_z": -106.0, "zone": [-104.0, -113.0]}],
		"goal": {"center": Vector3(0, 3.75, -119.5), "size": Vector3(WIDTH, 3.5, 9.0)},
	}


static func build() -> Node3D:
	var data := layout()
	var level := LevelBuilder.new_level()
	var geo := _group(level, "Geometry")
	var parts := _group(level, "Parts")
	var anchors := []
	var cut_lines := []

	for p in data["platforms"]:
		var depth: float = p[0] - p[1]
		geo.add_child(Parts.slab(Vector3(0, p[2] - 1.0, (p[0] + p[1]) / 2.0), Vector3(WIDTH, 2.0, depth), "ch2.Kraft"))
	# upper ledge of room 2 and the castle tower are tall
	geo.add_child(Parts.slab(Vector3(0, 2.0, -46.0), Vector3(WIDTH, 8.0, 12.0), "ch2.Corrugate"))
	var tower: Dictionary = data["tower"]
	geo.add_child(Parts.slab(Vector3(0, (tower["top"] - 1.0) / 2.0, (tower["near"] + tower["far"]) / 2.0),
		Vector3(WIDTH, tower["top"] + 1.0, tower["near"] - tower["far"]), "ch2.Corrugate"))
	geo.add_child(LevelBuilder.goal_flag(Vector3(3.0, tower["top"], -120.0)))

	# Room 1 · flap bridge: Ollie cuts the flap loose (it dangles), Wren straps it level to the far anchor.
	var fb: Dictionary = data["flap_bridge"]
	var flap: Node3D = Flap.new(fb["length"], 3.0, PI / 2.0, deg_to_rad(-75.0), true, 0.0)
	flap.name = "FlapBridge"
	flap.position = fb["hinge"]
	parts.add_child(flap)
	var flap_anchor: Node3D = Anchor.new()
	flap_anchor.name = "FlapAnchor"
	flap_anchor.position = Vector3(0, 0, -fb["length"] / 2.0)
	flap_anchor.strap_owner = flap
	flap.add_child(flap_anchor)
	anchors.append(flap_anchor)
	anchors.append(_anchor(parts, "FarAnchor", fb["far_anchor"]))
	cut_lines.append(_cut_line(parts, "FlapCut", fb["hinge"] + Vector3(0, 0.3, 0.2), 3.0, flap.release))

	# Room 2 · counterweight lift: Wren on the lift, Ollie snips the rope far away; the crate lands and
	# Wren (up top) tapes a zipline from it to the tower anchor, which reels Ollie up.
	var lift: Node3D = Lift.new(data["lift"]["low"], data["lift"]["high"])
	lift.name = "Lift"
	parts.add_child(lift)
	var crate: Node3D = Crate.new(data["crate"]["hang"], data["crate"]["floor"])
	crate.name = "Crate"
	parts.add_child(crate)
	crate.anchor.name = "CrateAnchor"
	anchors.append(crate.anchor)
	var rope_cut := _cut_line(parts, "RopeCut", data["crate"]["cut"], 0.8, crate.drop)
	rope_cut.rotation.z = PI / 2.0
	rope_cut.was_cut.connect(lift.rise)
	cut_lines.append(rope_cut)
	var tower_anchor: Vector3 = data["tower_anchor"]
	Parts.mesh(parts, Parts.cylinder(0.12, tower_anchor.y - 6.0), "ch2.Marker Black", Vector3(tower_anchor.x, (tower_anchor.y + 6.0) / 2.0, tower_anchor.z))
	anchors.append(_anchor(parts, "TowerAnchor", tower_anchor))

	# Room 3 · zipline relay: on each platform Ollie cuts the door open, Wren tapes a zipline down ahead.
	for i in data["doors"].size():
		var door: Dictionary = data["doors"][i]
		_door_wall(geo, door["z"], door["y"])
		var flap_door: Node3D = Flap.new(DOOR_HEIGHT, DOOR_WIDTH, PI / 2.0, 0.0)
		flap_door.name = "Door%d" % (i + 1)
		flap_door.position = Vector3(0, door["y"], door["z"] - 0.2)
		parts.add_child(flap_door)
		cut_lines.append(_cut_line(parts, "DoorCut%d" % (i + 1), Vector3(0, door["y"] + 0.3, door["z"] + 0.35), DOOR_WIDTH, flap_door.release))
	for i in data["ziplines"].size():
		var z: Array = data["ziplines"][i]
		anchors.append(_anchor(parts, "Zip%dStart" % (i + 1), z[0]))
		anchors.append(_anchor(parts, "Zip%dEnd" % (i + 1), z[1]))

	# Room 4 · castle climb: Wren tapes a bridge across, Ollie cuts the ramp loose so both climb the tower.
	anchors.append(_anchor(parts, "BridgeStart", data["bridge_anchors"][0]))
	anchors.append(_anchor(parts, "BridgeEnd", data["bridge_anchors"][1]))
	var ramp: Node3D = Flap.new(data["ramp"]["length"], 3.0, 0.0, deg_to_rad(210.0))
	ramp.name = "Ramp"
	ramp.position = data["ramp"]["hinge"]
	parts.add_child(ramp)
	cut_lines.append(_cut_line(parts, "RampCut", data["ramp"]["hinge"] + Vector3(0, 0.2, 0), 3.0, ramp.release))

	var zones := _group(level, "Zones")
	for i in data["checkpoints"].size():
		var cp: Dictionary = data["checkpoints"][i]
		level.game_state.checkpoints.append(LevelBuilder.spawns(cp["y"], cp["spawn_z"]))
		if cp.has("zone"):
			var zr: Array = cp["zone"]
			LevelBuilder.add_zone(level, zones, "checkpoint", {"center": Vector3(0, cp["y"] + 2.0, (zr[0] + zr[1]) / 2.0),
				"size": Vector3(WIDTH, 4.0, zr[0] - zr[1])}, i)
	LevelBuilder.add_zone(level, zones, "goal", data["goal"], 0)

	for n in anchors + cut_lines:
		level.drawings.append(n)
		level.by_name[n.name] = n
	for n in [flap, lift, crate, ramp]:
		level.by_name[n.name] = n
	for i in data["doors"].size():
		level.by_name["Door%d" % (i + 1)] = parts.get_node("Door%d" % (i + 1))

	var tape: Node = TapeGun.new()
	tape.drawings = anchors
	var scissors: Node = Scissors.new()
	scissors.drawings = cut_lines
	scissors.tape = tape
	LevelBuilder.add_players(level, {"p1": tape, "p2": scissors})
	return level


static func _group(level: Node3D, name: String) -> Node3D:
	var n := Node3D.new()
	n.name = name
	level.add_child(n)
	return n


static func _anchor(parent: Node3D, name: String, at: Vector3) -> Node3D:
	var a: Node3D = Anchor.new()
	a.name = name
	a.position = at
	parent.add_child(a)
	return a


static func _cut_line(parent: Node3D, name: String, at: Vector3, width: float, on_cut: Callable) -> Node3D:
	var c: Node3D = CutLine.new(width)
	c.name = name
	c.position = at
	c.was_cut.connect(on_cut)
	parent.add_child(c)
	return c


## A cardboard wall with a door-sized hole (the door flap fills it until cut). It runs EDGE_WING past both
## open side edges so the door can't be skipped by jumping around the wall's end.
static func _door_wall(geo: Node3D, z: float, y: float) -> void:
	var side := (WIDTH - DOOR_WIDTH) / 2.0 + Parts.EDGE_WING
	for sx in [-1.0, 1.0]:
		geo.add_child(Parts.slab(Vector3(sx * (DOOR_WIDTH / 2.0 + side / 2.0), y + WALL_HEIGHT / 2.0, z), Vector3(side, WALL_HEIGHT, 0.4), "ch2.Corrugate"))
	geo.add_child(Parts.slab(Vector3(0, y + (WALL_HEIGHT + DOOR_HEIGHT) / 2.0, z), Vector3(DOOR_WIDTH, WALL_HEIGHT - DOOR_HEIGHT, 0.4), "ch2.Corrugate"))
