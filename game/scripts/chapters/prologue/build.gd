extends RefCounted
## Prologue · The Attic. Hands only; teaches the shared moves through three co-op rooms (progress runs along −Z):
## 1. The trunk: a 1.7 m ledge no one can jump. Both grab the heavy trunk and push it to the ledge, then climb it.
## 2. The ladder: a 4.5 m wall. One holds the ladder (grab at its base) while the other climbs, then holds it from the top.
## 3. The blackout: a dark pit. One carries the flashlight (hands full: no jumping) to light the hidden
##    stepping stones; the other jumps across and steps on the switch that lowers a bridge. Goal: the attic window.

const LevelBuilder = preload("res://scripts/level/level_builder.gd")
const LevelData = preload("res://scripts/level/level_data.gd")
const Heavy = preload("res://scripts/game/moves/heavy.gd")
const Ladder = preload("res://scripts/game/moves/ladder.gd")
const Lamp = preload("res://scripts/chapters/prologue/lamp.gd")
const LitBody = preload("res://scripts/chapters/prologue/lit_body.gd")
const SwitchPlate = preload("res://scripts/chapters/prologue/switch_plate.gd")
const Looks = preload("res://scripts/render/looks.gd")

const WIDTH := LevelData.WIDTH
const LEDGE_Y := 1.7     ## above a standing jump (≈1.06 m), below a jump off the trunk
const UPPER_Y := 6.2     ## the ladder wall: 4.5 m
const START_Z := 4.0
const LEDGE_Z := -14.0   ## room 1's ledge face
const WALL_Z := -22.0    ## room 2's ladder wall face
const PIT_NEAR := -28.0
const STONE_DEPTH := 2.4
const STONE_GAP := 1.6   ## a running jump clears ≈3.6 m
const STONES := 3
const FAR_DEPTH := 10.0
const TRUNK_SIZE := Vector3(2.4, 0.8, 1.0)
const TRUNK_Z := -4.0    ## 9.5 m from the ledge: no solo dash-jump off it reaches


static func data() -> Dictionary:
	var stones := []
	var z := PIT_NEAR
	for i in STONES:
		stones.append({"near": z - STONE_GAP, "far": z - STONE_GAP - STONE_DEPTH})
		z -= STONE_GAP + STONE_DEPTH
	var pit_far := z - STONE_GAP
	var end_z := pit_far - FAR_DEPTH
	return {
		"trunk": Vector3(0, 0, TRUNK_Z),
		"ladder": Vector3(0, LEDGE_Y, WALL_Z),
		"lamp": Vector3(LevelData.LANE, UPPER_Y + 0.25, -25.5),
		"stones": stones,
		"pit_far": pit_far,
		"plate": Vector3(0, UPPER_Y, pit_far - 2.0),
		"end_z": end_z,
		"goal": {"center": Vector3(0, UPPER_Y + 1.75, end_z + 2.5), "size": Vector3(WIDTH, 3.5, 4.0)},
		"checkpoints": [
			{"y": 0.0, "spawn_z": 2.0, "zone": null},
			{"y": LEDGE_Y, "spawn_z": LEDGE_Z - 2.0, "zone": _span(LEDGE_Y, LEDGE_Z, WALL_Z)},
			{"y": UPPER_Y, "spawn_z": WALL_Z - 1.4, "zone": _span(UPPER_Y, WALL_Z, PIT_NEAR)},
		],
	}


static func build() -> Node3D:
	var d := data()
	var level := LevelBuilder.new_level()
	var geometry := Node3D.new()
	geometry.name = "Geometry"
	level.add_child(geometry)
	geometry.add_child(_floor(0.0, START_Z, LEDGE_Z))
	geometry.add_child(_floor(LEDGE_Y, LEDGE_Z, WALL_Z))
	geometry.add_child(_floor(UPPER_Y, WALL_Z, PIT_NEAR))
	geometry.add_child(_floor(UPPER_Y, d["pit_far"], d["end_z"]))
	# Back wall with the attic window: the goal.
	var wall := LevelBuilder.box_body(Vector3(0, UPPER_Y + 2.5, d["end_z"] - 0.2), Vector3(WIDTH, 5.0, 0.4))
	_paint(wall, "prologue.Old Wood", "prologue.Old Wood")
	geometry.add_child(wall)
	var glass := BoxMesh.new()
	glass.size = Vector3(2.4, 1.8, 0.05)
	var window := LevelBuilder.mesh_instance(glass, Looks.flat("prologue.Rain Window"), Vector3(0, UPPER_Y + 2.2, d["end_z"] + 0.03))
	window.name = "AtticWindow"
	geometry.add_child(window)
	geometry.add_child(LevelBuilder.goal_flag(Vector3(3.0, UPPER_Y, d["end_z"] + 1.0)))
	var dark := BoxMesh.new()  # the blackout: a dark floor far below the pit
	dark.size = Vector3(WIDTH, 0.2, PIT_NEAR - d["pit_far"])
	geometry.add_child(LevelBuilder.mesh_instance(dark, Looks.flat("prologue.Shadow Plum"), Vector3(0, UPPER_Y - 4.0, (PIT_NEAR + d["pit_far"]) / 2.0)))

	for cp in d["checkpoints"]:
		level.game_state.checkpoints.append(LevelBuilder.spawns(cp["y"], cp["spawn_z"]))
	var zones := Node3D.new()
	zones.name = "Zones"
	level.add_child(zones)
	for i in d["checkpoints"].size():
		if d["checkpoints"][i]["zone"] != null:
			LevelBuilder.add_zone(level, zones, "checkpoint", d["checkpoints"][i]["zone"], i)
	var pit_depth: float = PIT_NEAR - d["pit_far"]
	LevelBuilder.add_zone(level, zones, "lava", {"center": Vector3(0, UPPER_Y - 3.2, (PIT_NEAR + d["pit_far"]) / 2.0),
		"size": Vector3(WIDTH, 4.0, pit_depth)}, 0)
	LevelBuilder.add_zone(level, zones, "goal", d["goal"], 0)

	var props := Node3D.new()
	props.name = "Props"
	level.add_child(props)
	var trunk: Node3D = Heavy.new(TRUNK_SIZE, "prologue.Old Wood")
	trunk.name = "Trunk"
	trunk.position = d["trunk"]
	props.add_child(trunk)
	var ladder: Node3D = Ladder.new(UPPER_Y - LEDGE_Y)
	ladder.name = "Ladder"
	ladder.position = d["ladder"]
	props.add_child(ladder)
	var lamp: Node3D = Lamp.new()
	lamp.name = "Lamp"
	lamp.position = d["lamp"]
	props.add_child(lamp)
	for i in d["stones"].size():
		var s: Dictionary = d["stones"][i]
		var stone: Node3D = LitBody.new(Vector3(4.0, 0.4, STONE_DEPTH))
		stone.name = "Stone%d" % (i + 1)
		stone.position = Vector3(0, UPPER_Y - 0.2, (s["near"] + s["far"]) / 2.0)
		stone.lamp = lamp
		props.add_child(stone)
	var bridge: Node3D = LitBody.new(Vector3(WIDTH, 0.4, pit_depth), "prologue.Attic Dust")
	bridge.name = "Bridge"
	bridge.position = Vector3(0, UPPER_Y - 0.2, (PIT_NEAR + d["pit_far"]) / 2.0)
	props.add_child(bridge)
	var plate: Node3D = SwitchPlate.new(bridge)
	plate.name = "Switch"
	plate.position = d["plate"]
	props.add_child(plate)

	LevelBuilder.add_players(level, {})
	return level


## A floor slab from z_near to z_far (z_far < z_near) whose top is at `top`, reaching down to y = −2.
static func _floor(top: float, z_near: float, z_far: float) -> StaticBody3D:
	var body := LevelBuilder.box_body(Vector3(0, (top - 2.0) / 2.0, (z_near + z_far) / 2.0), Vector3(WIDTH, top + 2.0, z_near - z_far))
	_paint(body, "prologue.Old Wood", "prologue.Attic Dust")
	return body


static func _paint(body: Node, side: String, top: String) -> void:
	var meshes := body.get_children().filter(func(c): return c is MeshInstance3D)
	meshes[0].material_override = Looks.toon(side)
	meshes[1].material_override = Looks.toon(top)


static func _span(y: float, z_near: float, z_far: float) -> Dictionary:
	return {"center": Vector3(0, y + 1.5, (z_near + z_far) / 2.0), "size": Vector3(WIDTH, 3.0, z_near - z_far)}
