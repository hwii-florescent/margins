extends RefCounted
## Builds a playable level node tree from level_data.

const LevelRoot = preload("res://scripts/level/level.gd")
const LevelData = preload("res://scripts/level/level_data.gd")
const Player = preload("res://scripts/game/player.gd")
const Caterpillar = preload("res://scripts/game/caterpillar.gd")
const Bird = preload("res://scripts/game/bird.gd")
const Cloud = preload("res://scripts/game/cloud.gd")
const Flower = preload("res://scripts/game/flower.gd")
const CrayonTool = preload("res://scripts/game/crayon_tool.gd")
const KazooTool = preload("res://scripts/game/kazoo_tool.gd")
const Zone = preload("res://scripts/game/zone.gd")
const GameState = preload("res://scripts/game/game_state.gd")
const CueMarker = preload("res://scripts/render/cue_markers.gd")
const Looks = preload("res://scripts/render/looks.gd")


static func build(data: Dictionary = LevelData.chapter_one()) -> Node3D:
	var level: Node3D = LevelRoot.new()
	level.name = "Level"
	level.game_state = GameState.new()
	level.game_state.name = "GameState"
	level.add_child(level.game_state)

	var geometry := Node3D.new()
	geometry.name = "Geometry"
	level.add_child(geometry)
	for p in data["platforms"]:
		geometry.add_child(_box_body(p["center"], p["size"]))
	for lava in data["lava"]:
		# Lava surface sits just under the gap's edges so the danger is visible from the cameras.
		var glow := _mesh(BoxMesh.new(), Looks.flat("ch1.Apple Red"), lava["center"] + Vector3(0, lava["size"].y / 2.0 - 0.9, 0))
		(glow.mesh as BoxMesh).size = Vector3(lava["size"].x + 0.4, 0.2, lava["size"].z + 0.4)
		geometry.add_child(glow)
	geometry.add_child(_goal_flag(data["goal"]["center"] + Vector3(3.0, -1.75, 0)))

	for cp in data["checkpoints"]:
		level.game_state.checkpoints.append({
			"p1": Vector3(-LevelData.LANE, cp["y"] + 0.1, cp["spawn_z"]),
			"p2": Vector3(LevelData.LANE, cp["y"] + 0.1, cp["spawn_z"]),
		})

	var zones := Node3D.new()
	zones.name = "Zones"
	level.add_child(zones)
	for lava in data["lava"]:
		_add_zone(level, zones, "lava", lava, 0)
	for i in data["checkpoints"].size():
		var zone_data = data["checkpoints"][i]["zone"]
		if zone_data != null:
			_add_zone(level, zones, "checkpoint", zone_data, i)
	_add_zone(level, zones, "goal", data["goal"], 0)

	var drawings := Node3D.new()
	drawings.name = "Drawings"
	level.add_child(drawings)
	for c in data["caterpillars"]:
		_add_drawing(level, drawings, Caterpillar.new(c["tail"], c["length"]), c["name"])
	var bird_data: Dictionary = data["bird"]
	_add_drawing(level, drawings, Bird.new(bird_data["low"], bird_data["high"]), bird_data["name"])
	var cloud_data: Dictionary = data["cloud"]
	for i in cloud_data["flowers"].size():
		var flower := Flower.new(Vector3(0, LevelData.PLATEAU, cloud_data["flowers"][i]), LevelData.FLOWER_HEIGHTS[i], i)
		flower.name = "Flower%d" % (i + 1)
		drawings.add_child(flower)
		level.flowers.append(flower)
	_add_drawing(level, drawings, Cloud.new(cloud_data["position"], level.flowers), cloud_data["name"])

	var markers := Node3D.new()
	markers.name = "Markers"
	level.add_child(markers)
	for drawing in level.drawings:
		var marker: Node3D = CueMarker.new(drawing, 2.2 if drawing.name == "cloud" else 1.6)
		markers.add_child(marker)
		drawing.set_meta("marker", marker)

	for id in ["p1", "p2"]:
		var player: CharacterBody3D = Player.new()
		player.player_id = id
		player.name = "Wren" if id == "p1" else "Ollie"
		player.tool = CrayonTool.new() if id == "p1" else KazooTool.new()
		player.tool.drawings = level.drawings
		player.add_child(player.tool)
		level.add_child(player)
		player.position = level.game_state.checkpoints[0][id]
		level.players[id] = player
	return level


static func _box_body(center: Vector3, size: Vector3) -> StaticBody3D:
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
	body.add_child(_mesh(cliff, Looks.toon("ch2.Kraft"), Vector3.ZERO))
	var grass := BoxMesh.new()
	grass.size = Vector3(size.x + 0.1, 0.3, size.z + 0.1)
	body.add_child(_mesh(grass, Looks.toon("ch1.Grass Crayon"), Vector3(0, size.y / 2.0 - 0.12, 0)))
	return body


static func _mesh(mesh: Mesh, material: Material, position: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = material
	mi.position = position
	return mi


static func _goal_flag(base: Vector3) -> Node3D:
	var flag := Node3D.new()
	flag.name = "GoalFlag"
	flag.position = base
	var pole := CylinderMesh.new()
	pole.top_radius = 0.06
	pole.bottom_radius = 0.06
	pole.height = 3.0
	flag.add_child(_mesh(pole, Looks.toon("graphite"), Vector3(0, 1.5, 0)))
	var cloth := PrismMesh.new()
	cloth.size = Vector3(1.0, 1.3, 0.08)
	var cloth_mi := _mesh(cloth, Looks.toon("highlight"), Vector3(0.65, 2.5, 0))
	cloth_mi.rotation.z = -PI / 2.0
	flag.add_child(cloth_mi)
	return flag


static func _add_zone(level: Node3D, parent: Node3D, kind: String, data: Dictionary, index: int) -> void:
	var zone: Area3D = Zone.new(kind, data["size"], index)
	zone.name = "%s_%d" % [kind, parent.get_child_count()]
	zone.position = data["center"]
	parent.add_child(zone)
	level.wire_zone(zone)


static func _add_drawing(level: Node3D, parent: Node3D, drawing: Node3D, name: String) -> void:
	drawing.name = name
	parent.add_child(drawing)
	level.drawings.append(drawing)
	level.by_name[name] = drawing
