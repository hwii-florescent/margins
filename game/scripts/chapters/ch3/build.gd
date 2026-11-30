extends RefCounted
## Chapter 3 · The Panel Seas: POW! Gloves (Wren) + Speech Bubbles (Ollie). Progress runs along -Z.
## Room 1 bubble ferry: Ollie rides his bubble, Wren POWs it across the gutter; on the far side he steps on
## the button that drops a gutter bridge for her. Room 2 bubble stairs: Ollie puts up bubbles, Wren climbs
## them to POW the high bell that opens the panel gate to the goal. Positions live in layout().

const LevelBuilder = preload("res://scripts/level/level_builder.gd")
const Parts = preload("res://scripts/chapters/ch2/parts.gd")
const PowGloves = preload("res://scripts/chapters/ch3/pow_gloves.gd")
const SpeechBubbles = preload("res://scripts/chapters/ch3/speech_bubbles.gd")
const Bell = preload("res://scripts/chapters/ch3/bell.gd")
const SwitchBlock = preload("res://scripts/chapters/ch3/switch_block.gd")
const Plate = preload("res://scripts/chapters/ch3/plate.gd")

const WIDTH := 10.0


static func layout() -> Dictionary:
	return {
		# near z, far z, top y. The gutter between them is 14 m: wider than a glide off a risen bubble.
		"platforms": [[4.0, -8.0, 0.0], [-22.0, -46.0, 0.0]],
		"gutter": {"near": -8.0, "far": -22.0},
		"plate": Vector3(0.6, 0.3, -27.5),
		"bell": Vector3(-3.0, 3.5, -35.0),
		"gate": {"center": Vector3(0, 2.5, -38.0), "size": Vector3(WIDTH, 5.0, 0.6)},
		"goal": {"center": Vector3(0, 1.75, -43.0), "size": Vector3(WIDTH, 3.5, 5.0)},
	}


static func build() -> Node3D:
	var data := layout()
	var level := LevelBuilder.new_level()
	var geo := _group(level, "Geometry")
	var parts := _group(level, "Parts")
	for p in data["platforms"]:
		geo.add_child(Parts.slab(Vector3(0, p[2] - 1.0, (p[0] + p[1]) / 2.0), Vector3(WIDTH, 2.0, p[0] - p[1]), "ch3.Newsprint"))
		for sx in [-1.0, 1.0]:   # black panel borders
			geo.add_child(Parts.slab(Vector3(sx * (WIDTH / 2.0 + 0.1), p[2] - 0.9, (p[0] + p[1]) / 2.0), Vector3(0.2, 2.2, p[0] - p[1]), "ch3.Key Black"))
	geo.add_child(LevelBuilder.goal_flag(Vector3(3.0, 0, -44.0)))

	var gutter: Dictionary = data["gutter"]
	var bridge: StaticBody3D = SwitchBlock.new(Vector3(3.0, 0.3, gutter["near"] - gutter["far"] + 0.4), "ch3.Process Cyan", false)
	bridge.name = "GutterBridge"
	bridge.position = Vector3(0, -0.15, (gutter["near"] + gutter["far"]) / 2.0)
	parts.add_child(bridge)
	var plate: Area3D = Plate.new()
	plate.name = "Plate"
	plate.position = data["plate"]
	plate.pressed.connect(bridge.set_solid.bind(true))
	parts.add_child(plate)

	var bell: Node3D = Bell.new()
	bell.name = "Bell"
	bell.position = data["bell"]
	parts.add_child(bell)
	var gate: StaticBody3D = SwitchBlock.new(data["gate"]["size"], "ch3.Process Magenta", true)
	gate.name = "Gate"
	gate.position = data["gate"]["center"]
	bell.rang.connect(gate.set_solid.bind(false))
	parts.add_child(gate)

	level.game_state.checkpoints.append(LevelBuilder.spawns(0.0, 2.0))
	var zones := _group(level, "Zones")
	LevelBuilder.add_zone(level, zones, "goal", data["goal"], 0)

	level.drawings.append(bell)
	for n in [bridge, plate, bell, gate]:
		level.by_name[n.name] = n

	var gloves: Node = PowGloves.new()
	var speech: Node = SpeechBubbles.new()
	gloves.drawings = [bell] + speech.bubbles
	LevelBuilder.add_players(level, {"p1": gloves, "p2": speech})
	return level


static func _group(level: Node3D, name: String) -> Node3D:
	var n := Node3D.new()
	n.name = name
	level.add_child(n)
	return n
