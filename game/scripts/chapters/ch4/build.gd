extends RefCounted
## Chapter 4 · Notebook Nights: Clicky Pen (Wren) + Desk Lamp (Ollie). Progress runs along −Z.
## A tall page at x = 0 splits the notebook: Wren walks its left side, Ollie its right. His lamp
## shines through the page, so props on his side cast solid shadows on hers; her pen flips the
## orange-inked things on both sides between solid and see-through. Neither can finish alone: the
## page runs past both ends of the floor and the ink gate past the open edge, so no one jumps round them.
##
## Room 1 · Shadow stairs: Ollie stands on his lamp spot facing the page and lights a row of
##   pencils; their shadows are steps up Wren's cliff. From up there she clicks his ink gate open.
## Room 2 · Light gate: an inked wall stops the beam before a ruler whose shadow would bridge
##   Wren's gap. One click opens the gate (light passes, her bridge appears) and makes Ollie's ink
##   bridge solid. He holds the light until she is across, then walks his own bridge.
## Room 3 · Rhythm crossing: three ink platforms over Ollie's lava, every other one solid. He jumps,
##   and while he's in the air she clicks ("Ready? ...Click!") so the next one appears under him.
##   The solid ones alone are too far apart to jump between.

const LevelBuilder = preload("res://scripts/level/level_builder.gd")
const Looks = preload("res://scripts/render/looks.gd")
const InkBlock = preload("res://scripts/chapters/ch4/ink_block.gd")
const ShadowCaster = preload("res://scripts/chapters/ch4/shadow_caster.gd")
const ClickyPen = preload("res://scripts/chapters/ch4/clicky_pen_tool.gd")
const DeskLamp = preload("res://scripts/chapters/ch4/desk_lamp_tool.gd")
const Cue = preload("res://scripts/chapters/ch4/cue.gd")

const WIDTH := 10.0          ## both lanes together; the page splits them at x = 0
const PAGE_HALF := 0.1
## The page and Ollie's ink gate run this far past the open floor edges, so getting round their
## ends means a jump out and back of about 9 m, well past one player's 6 m flat reach.
const OVERHANG := 4.0
const START_Z := 4.0
const STEP_RISE := 0.9       ## one jump per step, the same rise as Chapter 1's flowers
const STEP_SPACING := 2.0
const STEP_LENGTH := 1.8
const PROP_X := 1.0          ## props hang this far from the page on Ollie's side
const PROP_THICKNESS := 0.3
const LAMP_X := 4.3          ## Ollie's lamp spots
const CLIFF_NEAR := -12.0
const CLIFF_FAR := -20.0
const CLIFF_TOP := 4.5       ## five steps up: unreachable without the shadows
const GATE_Z := -14.0        ## Ollie's ink gate in room 1
const GAP_NEAR := -30.0      ## room 2's gap, both lanes
const GAP := 10.0
const RHYTHM_NEAR := -50.0   ## room 3's lava, Ollie's lane only
## Ink platforms (near, far z); the 1st and 3rd start solid, 10 m apart: no jump, glide or dash
## clears that (Chapter 1's gap), so the middle one must be clicked in under him.
const BEATS := [[-51.0, -54.0], [-55.0, -63.0], [-64.0, -67.0]]
const RHYTHM_FAR := -68.0
const END_Z := -76.0
const GOAL_DEPTH := 4.0

const LAMP_SPOTS := [Vector3(LAMP_X, 0, -7.0), Vector3(LAMP_X, 0, GAP_NEAR + 2.0)]
const GOAL_Z := END_Z + GOAL_DEPTH / 2.0


## The room-1 pencils: name, the top of the step its shadow makes, and z.
static func steps() -> Array:
	var list := []
	for i in 4:
		list.append({"name": "pencil_%d" % (i + 1), "top": STEP_RISE * (i + 1),
			"z": CLIFF_NEAR + 2.0 + STEP_SPACING * (3 - i)})
	return list


static func build() -> Node3D:
	var level := LevelBuilder.new_level()
	var geometry := _group(level, "Geometry")
	var far_z := GAP_NEAR - GAP
	geometry.add_child(slab(Vector3(0, -1, (START_Z + GAP_NEAR) / 2.0), Vector3(WIDTH, 2, START_Z - GAP_NEAR), "ch4.Graph Paper"))
	geometry.add_child(slab(Vector3(0, -1, (far_z + RHYTHM_NEAR) / 2.0), Vector3(WIDTH, 2, far_z - RHYTHM_NEAR), "ch4.Graph Paper"))
	geometry.add_child(slab(Vector3(0, -1, (RHYTHM_FAR + END_Z) / 2.0), Vector3(WIDTH, 2, RHYTHM_FAR - END_Z), "ch4.Graph Paper"))
	var lane := WIDTH / 2.0 - PAGE_HALF
	var rhythm_center := (RHYTHM_NEAR + RHYTHM_FAR) / 2.0
	geometry.add_child(slab(Vector3(-(PAGE_HALF + lane / 2.0), -1, rhythm_center), Vector3(lane, 2, RHYTHM_NEAR - RHYTHM_FAR), "ch4.Graph Paper"))
	var rhythm_glow := BoxMesh.new()
	rhythm_glow.size = Vector3(lane + 0.2, 0.2, RHYTHM_NEAR - RHYTHM_FAR + 0.4)
	geometry.add_child(LevelBuilder.mesh_instance(rhythm_glow, Looks.flat("ch4.Margin Red"), Vector3(PAGE_HALF + lane / 2.0, -0.9, rhythm_center)))
	geometry.add_child(slab(Vector3(-(PAGE_HALF + lane / 2.0), CLIFF_TOP / 2.0, (CLIFF_NEAR + CLIFF_FAR) / 2.0),
		Vector3(lane, CLIFF_TOP, CLIFF_NEAR - CLIFF_FAR), "ch4.Ruled Blue"))
	geometry.add_child(slab(Vector3(0, 3, (START_Z + END_Z) / 2.0), Vector3(PAGE_HALF * 2.0, 18, START_Z - END_Z + OVERHANG * 2.0), "paper"))
	var lava_glow := BoxMesh.new()
	lava_glow.size = Vector3(WIDTH + 0.4, 0.2, GAP + 0.4)
	geometry.add_child(LevelBuilder.mesh_instance(lava_glow, Looks.flat("ch4.Margin Red"), Vector3(0, -0.9, GAP_NEAR - GAP / 2.0)))
	for spot in LAMP_SPOTS:
		var pad := CylinderMesh.new()
		pad.top_radius = 0.7
		pad.bottom_radius = 0.7
		pad.height = 0.04
		var pad_mi := LevelBuilder.mesh_instance(pad, Looks.flat("ollieLight"), spot + Vector3(0, 0.02, 0))
		pad_mi.add_child(Cue.new(Vector3(0, 0.6, 0), "ollie"))
		geometry.add_child(pad_mi)
	geometry.add_child(LevelBuilder.goal_flag(Vector3(3.0, 0, GOAL_Z)))

	level.game_state.checkpoints.append(LevelBuilder.spawns(0.0, 2.0))
	level.game_state.checkpoints.append(LevelBuilder.spawns(0.0, -22.0))
	level.game_state.checkpoints.append(LevelBuilder.spawns(0.0, far_z - 3.0))
	var zones := _group(level, "Zones")
	LevelBuilder.add_zone(level, zones, "lava", {"center": Vector3(0, -3.25, GAP_NEAR - GAP / 2.0), "size": Vector3(WIDTH, 5.5, GAP)}, 0)
	LevelBuilder.add_zone(level, zones, "lava", {"center": Vector3(PAGE_HALF + lane / 2.0, -3.25, rhythm_center), "size": Vector3(lane, 5.5, RHYTHM_NEAR - RHYTHM_FAR)}, 0)
	LevelBuilder.add_zone(level, zones, "checkpoint", {"center": Vector3(0, 2, -22.25), "size": Vector3(WIDTH, 4, 3.5)}, 1)
	LevelBuilder.add_zone(level, zones, "checkpoint", {"center": Vector3(0, 2, far_z - 3.0), "size": Vector3(WIDTH, 4, 6)}, 2)
	LevelBuilder.add_zone(level, zones, "goal", {"center": Vector3(0, 1.75, GOAL_Z), "size": Vector3(WIDTH, 3.5, GOAL_DEPTH)}, 0)

	var props := _group(level, "Props")
	var casters := []
	for step in steps():
		var center := Vector3(PROP_X, step["top"] - PROP_THICKNESS / 2.0, step["z"])
		casters.append(_add(level, props, ShadowCaster.new(center, Vector3(PROP_THICKNESS, PROP_THICKNESS, STEP_LENGTH), 0.0, PAGE_HALF), step["name"]))
	casters.append(_add(level, props, ShadowCaster.new(Vector3(PROP_X, -PROP_THICKNESS / 2.0, GAP_NEAR - GAP / 2.0),
		Vector3(PROP_THICKNESS, PROP_THICKNESS, GAP + 2.0), 0.0, PAGE_HALF), "ruler"))

	var ink := _group(level, "Ink")
	var blocks := []
	blocks.append(_add(level, ink, InkBlock.new(Vector3(PAGE_HALF + (lane + OVERHANG) / 2.0, 2.0, GATE_Z), Vector3(lane + OVERHANG, 4.0, 0.6), true), "ink_gate"))
	blocks.append(_add(level, ink, InkBlock.new(Vector3(2.6, 1.0, GAP_NEAR - 4.0), Vector3(0.4, 4.0, GAP + 4.0), true, true), "light_gate"))
	blocks.append(_add(level, ink, InkBlock.new(Vector3(2.6, -0.2, GAP_NEAR - GAP / 2.0), Vector3(4.8, 0.4, GAP + 1.0), false), "ink_bridge"))
	for i in BEATS.size():
		var near: float = BEATS[i][0]
		var far: float = BEATS[i][1]
		blocks.append(_add(level, ink, InkBlock.new(Vector3(2.6, -0.2, (near + far) / 2.0), Vector3(4.8, 0.4, near - far), i % 2 == 0), "beat_%d" % (i + 1)))

	var pen := ClickyPen.new()
	pen.drawings = blocks
	var lamp := DeskLamp.new()
	lamp.drawings = casters
	lamp.blockers = blocks
	LevelBuilder.add_players(level, {"p1": pen, "p2": lamp})
	return level


## A solid gray-box block in a palette color (box_body is Chapter 1's kraft-and-grass look).
static func slab(center: Vector3, size: Vector3, key: String) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = center
	body.collision_layer = 1
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	var mesh := BoxMesh.new()
	mesh.size = size
	body.add_child(LevelBuilder.mesh_instance(mesh, Looks.toon(key), Vector3.ZERO))
	return body


static func _group(level: Node3D, name: String) -> Node3D:
	var node := Node3D.new()
	node.name = name
	level.add_child(node)
	return node


## Adds a chapter entity under `parent` and registers it in level.by_name (not level.drawings:
## these aren't Chapter 1 drawings).
static func _add(level: Node3D, parent: Node3D, node: Node3D, name: String) -> Node3D:
	node.name = name
	parent.add_child(node)
	level.by_name[name] = node
	return node
