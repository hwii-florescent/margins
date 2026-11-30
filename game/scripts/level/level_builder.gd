extends RefCounted
## Builds Chapter 1 from level_data, and holds the shared helpers every chapter builder uses
## (new_level, spawns, add_players, box_body, mesh_instance, goal_flag, add_zone, add_drawing).

const LevelRoot = preload("res://scripts/level/level.gd")
const LevelData = preload("res://scripts/level/level_data.gd")
const Player = preload("res://scripts/game/player.gd")
const Caterpillar = preload("res://scripts/game/caterpillar.gd")
const Bird = preload("res://scripts/game/bird.gd")
const Cloud = preload("res://scripts/game/cloud.gd")
const Flower = preload("res://scripts/game/flower.gd")
const CrayonTool = preload("res://scripts/game/crayon_tool.gd")
const KazooTool = preload("res://scripts/game/kazoo_tool.gd")
const Lamp = preload("res://scripts/game/lamp.gd")
const Eraser = preload("res://scripts/game/eraser.gd")
const Rocket = preload("res://scripts/game/rocket.gd")
const RocketPart = preload("res://scripts/game/rocket_part.gd")
const ScribbleBeast = preload("res://scripts/game/scribble_beast.gd")
const Zone = preload("res://scripts/game/zone.gd")
const GameState = preload("res://scripts/game/game_state.gd")
const CueMarker = preload("res://scripts/render/cue_markers.gd")
const Looks = preload("res://scripts/render/looks.gd")


static func build(data: Dictionary = LevelData.chapter_one()) -> Node3D:
	var level := new_level()

	var geometry := Node3D.new()
	geometry.name = "Geometry"
	level.add_child(geometry)
	for p in data["platforms"]:
		geometry.add_child(box_body(p["center"], p["size"]))
	for lava in data["lava"]:
		# Lava surface sits just under the gap's edges so the danger is visible from the cameras.
		var glow := BoxMesh.new()
		glow.size = Vector3(lava["size"].x + 0.4, 0.2, lava["size"].z + 0.4)
		geometry.add_child(mesh_instance(glow, Looks.flat("ch1.Apple Red"), lava["center"] + Vector3(0, lava["size"].y / 2.0 - 0.9, 0)))
	geometry.add_child(goal_flag(data["goal"]["center"] + Vector3(3.0, -1.75, 0)))

	for cp in data["checkpoints"]:
		level.game_state.checkpoints.append(spawns(cp["y"], cp["spawn_z"]))

	var zones := Node3D.new()
	zones.name = "Zones"
	level.add_child(zones)
	for lava in data["lava"]:
		add_zone(level, zones, "lava", lava, 0)
	for i in data["checkpoints"].size():
		var zone_data = data["checkpoints"][i]["zone"]
		if zone_data != null:
			add_zone(level, zones, "checkpoint", zone_data, i)
	add_zone(level, zones, "goal", data["goal"], 0)

	var drawings := Node3D.new()
	drawings.name = "Drawings"
	level.add_child(drawings)
	for c in data["caterpillars"]:
		add_drawing(level, drawings, Caterpillar.new(c["tail"], c["length"]), c["name"])
	var bird_data: Dictionary = data["bird"]
	add_drawing(level, drawings, Bird.new(bird_data["low"], bird_data["high"]), bird_data["name"])
	var cloud_data: Dictionary = data["cloud"]
	for i in cloud_data["flowers"].size():
		var flower := Flower.new(Vector3(0, LevelData.PLATEAU, cloud_data["flowers"][i]), LevelData.FLOWER_HEIGHTS[i], i)
		flower.name = "Flower%d" % (i + 1)
		drawings.add_child(flower)
		level.flowers.append(flower)
	add_drawing(level, drawings, Cloud.new(cloud_data["position"], level.flowers), cloud_data["name"])

	# room 5 · Protect: a lamp that scares the Erasers away
	var room5: Dictionary = data["room5"]
	var room5_lamp := Lamp.new(room5["lamp"]["base"])
	add_drawing(level, drawings, room5_lamp, room5["lamp"]["name"])

	# set piece · crayon rocket: three missing parts and the booster ride along with it
	var rocket_parts := []
	for part_name in ["fin_left", "fin_right", "nose"]:
		var part := RocketPart.new("nose" if part_name == "nose" else "fin")
		part.enabled = false
		add_drawing(level, drawings, part, "rocket_" + part_name)
		rocket_parts.append(part)
	var booster := RocketPart.new("booster")
	booster.enabled = false
	add_drawing(level, drawings, booster, "rocket_booster")

	# boss · the Scribble Beast: four lamps and the giant nightlight
	var arena: Dictionary = data["arena"]
	var arena_lamps := []
	for i in arena["lamps"].size():
		var lamp := Lamp.new(arena["lamps"][i])
		add_drawing(level, drawings, lamp, "lamp_%d" % (i + 2))
		arena_lamps.append(lamp)
	var nightlight := Lamp.new(arena["nightlight"], LevelData.NIGHTLIGHT_SIZE)
	nightlight.enabled = false
	add_drawing(level, drawings, nightlight, "nightlight")

	var markers := Node3D.new()
	markers.name = "Markers"
	level.add_child(markers)
	for drawing in level.drawings:
		var marker: Node3D = CueMarker.new(drawing, drawing.marker_height)
		markers.add_child(marker)
		drawing.set_meta("marker", marker)

	var set_piece := Node3D.new()
	set_piece.name = "SetPiece"
	level.add_child(set_piece)
	var rocket: Node3D = Rocket.new(level, data["rocket"]["path"], data["rocket"]["deck"])
	rocket.name = "Rocket"
	rocket.parts = rocket_parts
	rocket.booster = booster
	set_piece.add_child(rocket)

	var boss := Node3D.new()
	boss.name = "Boss"
	level.add_child(boss)
	var gate := box_body(arena["gate"]["center"], arena["gate"]["size"])
	gate.name = "Gate"
	gate.add_to_group("net_sync")
	boss.add_child(gate)
	var beast: Node3D = ScribbleBeast.new(arena_lamps, nightlight, gate)
	beast.name = "ScribbleBeast"
	beast.position = arena["beast"]
	boss.add_child(beast)

	var enemies := Node3D.new()
	enemies.name = "Enemies"
	level.add_child(enemies)
	for i in room5["erasers"].size():
		var eraser: Node3D = Eraser.new(level, room5["erasers"][i], room5["bounds"], [room5_lamp])
		eraser.name = "Eraser%d" % (i + 1)
		enemies.add_child(eraser)

	add_players(level, {"p1": CrayonTool.new(), "p2": KazooTool.new()})
	return level


## An empty level root with its game state. Add geometry, checkpoints (spawns), zones, then add_players.
static func new_level() -> Node3D:
	var level: Node3D = LevelRoot.new()
	level.name = "Level"
	level.game_state = GameState.new()
	level.game_state.name = "GameState"
	level.add_child(level.game_state)
	return level


## A checkpoint's spawn points: Wren on the left lane, Ollie on the right, standing on floor_y at z.
static func spawns(floor_y: float, z: float) -> Dictionary:
	return {"p1": Vector3(-LevelData.LANE, floor_y + 0.1, z), "p2": Vector3(LevelData.LANE, floor_y + 0.1, z)}


## Adds Wren (p1) and Ollie (p2) at checkpoint 0. `tools` maps "p1"/"p2" to a tool node or nothing
## (hands only). A tool with an empty `drawings` list aims at level.drawings.
static func add_players(level: Node3D, tools: Dictionary) -> void:
	for id in ["p1", "p2"]:
		var player: CharacterBody3D = Player.new()
		player.player_id = id
		player.name = "Wren" if id == "p1" else "Ollie"
		player.tool = tools.get(id)
		if player.tool != null:
			if "drawings" in player.tool and player.tool.drawings.is_empty():
				player.tool.drawings = level.drawings
			player.add_child(player.tool)
		level.add_child(player)
		player.position = level.game_state.checkpoints[0][id]
		level.players[id] = player


## Stand-in for a chapter that isn't built yet: one flat platform, hands only, a goal 18 m ahead.
static func placeholder() -> Node3D:
	var level := new_level()
	var geometry := Node3D.new()
	geometry.name = "Geometry"
	level.add_child(geometry)
	geometry.add_child(box_body(Vector3(0, -1.0, -8.0), Vector3(LevelData.WIDTH, 2.0, 24.0)))
	level.game_state.checkpoints.append(spawns(0.0, 2.0))
	var zones := Node3D.new()
	zones.name = "Zones"
	level.add_child(zones)
	add_zone(level, zones, "goal", {"center": Vector3(0, 1.75, -16.0), "size": Vector3(LevelData.WIDTH, 3.5, 4.0)}, 0)
	geometry.add_child(goal_flag(Vector3(3.0, 0, -16.0)))
	add_players(level, {})
	return level


static func box_body(center: Vector3, size: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = center
	body.collision_layer = 1
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	var cliff := BoxMesh.new()
	cliff.size = size
	body.add_child(mesh_instance(cliff, Looks.toon("ch2.Kraft"), Vector3.ZERO))
	var grass := BoxMesh.new()
	grass.size = Vector3(size.x + 0.1, 0.3, size.z + 0.1)
	body.add_child(mesh_instance(grass, Looks.toon("ch1.Grass Crayon"), Vector3(0, size.y / 2.0 - 0.12, 0)))
	return body


static func mesh_instance(mesh_: Mesh, material: Material, position: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh_
	mi.material_override = material
	mi.position = position
	return mi


static func goal_flag(base: Vector3) -> Node3D:
	var flag := Node3D.new()
	flag.name = "GoalFlag"
	flag.position = base
	var pole := CylinderMesh.new()
	pole.top_radius = 0.06
	pole.bottom_radius = 0.06
	pole.height = 3.0
	flag.add_child(mesh_instance(pole, Looks.toon("graphite"), Vector3(0, 1.5, 0)))
	var cloth := PrismMesh.new()
	cloth.size = Vector3(1.0, 1.3, 0.08)
	var cloth_mi := mesh_instance(cloth, Looks.toon("highlight"), Vector3(0.65, 2.5, 0))
	cloth_mi.rotation.z = -PI / 2.0
	flag.add_child(cloth_mi)
	return flag


static func add_zone(level: Node3D, parent: Node3D, kind: String, data: Dictionary, index: int) -> void:
	var zone: Area3D = Zone.new(kind, data["size"], index)
	zone.name = "%s_%d" % [kind, parent.get_child_count()]
	zone.position = data["center"]
	parent.add_child(zone)
	level.wire_zone(zone)


static func add_drawing(level: Node3D, parent: Node3D, drawing: Node3D, name: String) -> void:
	drawing.name = name
	parent.add_child(drawing)
	level.drawings.append(drawing)
	level.by_name[name] = drawing
