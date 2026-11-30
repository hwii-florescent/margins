extends RefCounted
## Chapter 5 · The Unfinished: Pencil + Ink, traded halfway. Progress runs along −Z.
## Every crossing is two blue construction lines over a gap. The first is reachable from the ledge;
## the second is out of pencil reach from it. The pencil can't trace from a sketch, so the ink holder
## must ink the first line before the pencil holder, standing on it, can trace the second; the last
## line is crossed in the few seconds before it fades (or inked, if there's ink to spare).
##
## Room 1 · Sketch bridge: Wren pencils, Ollie inks.
## The swap pad: both stand on it and trade tools (Wren takes the Ink, Ollie the Pencil); the ink
##   refills and the paper wall ahead lifts.
## Room 2 · The Blank: two crossings with ink for exactly two lines, while the Blank, a white wall,
##   advances from behind erasing every line it reaches. Caught, the room resets.

const LevelBuilder = preload("res://scripts/level/level_builder.gd")
const Looks = preload("res://scripts/render/looks.gd")
const Ch4 = preload("res://scripts/chapters/ch4/build.gd")
const SketchLine = preload("res://scripts/chapters/ch5/sketch_line.gd")
const PencilTool = preload("res://scripts/chapters/ch5/pencil_tool.gd")
const InkTool = preload("res://scripts/chapters/ch5/ink_tool.gd")
const Swap = preload("res://scripts/chapters/ch5/swap.gd")
const Blank = preload("res://scripts/chapters/ch5/blank.gd")
const Cue = preload("res://scripts/chapters/ch4/cue.gd")

const WIDTH := 10.0
const START_Z := 4.0
const LINE_WIDTH := 4.0
const LINE_THICKNESS := 0.4
const EDGE_GAP := 1.0      ## ledge → first line → second line → far ledge: one hop each
## Solo-proof distances are at least 10 m, Chapter 1's gap (no jump, glide or dash clears it):
## ledge → second line, and the end of a bare sketch of the first line → far ledge.
const FIRST_LINE := 8.5    ## also puts the second line out of pencil reach from the ledge
const SECOND_LINE := 8.0
const CROSSING := EDGE_GAP * 3.0 + FIRST_LINE + SECOND_LINE
const ROOM1_NEAR := -8.0
const AFTER_ROOM1 := ROOM1_NEAR - CROSSING
const SWAP_DEPTH := 4.0
const SWAP_Z := AFTER_ROOM1 - 6.5
const WALL_Z := SWAP_Z - SWAP_DEPTH / 2.0 - 0.5
const BLANK_TRIGGER_Z := WALL_Z - 5.0
const BLANK_START_Z := BLANK_TRIGGER_Z + 6.5  ## just behind the cameras: in view within seconds
const MID_FLOOR := 3.5
const CROSSINGS := [ROOM1_NEAR, WALL_Z - 6.5, WALL_Z - 6.5 - CROSSING - MID_FLOOR]  ## near edges: room 1, the Blank's two
const GOAL_DEPTH := 4.0
const END_Z: float = CROSSINGS[2] - CROSSING - 9.5
const GOAL_Z := END_Z + GOAL_DEPTH / 2.0
const INK_FIRST_HALF := 2
const INK_SECOND_HALF := 2  ## exactly the two first lines of the Blank's crossings

const SPAWNS := [2.0, AFTER_ROOM1 - 2.0, WALL_Z - 3.0]  ## checkpoint spawn z: start, after room 1, after the swap


## Line name, center and size, crossing by crossing ("line_1a", "line_1b", "line_2a", ...).
static func lines() -> Array:
	var list := []
	for i in CROSSINGS.size():
		var near: float = CROSSINGS[i]
		var a_z := near - EDGE_GAP - FIRST_LINE / 2.0
		var b_z := near - EDGE_GAP * 2.0 - FIRST_LINE - SECOND_LINE / 2.0
		list.append({"name": "line_%da" % (i + 1), "center": Vector3(0, -LINE_THICKNESS / 2.0, a_z), "size": Vector3(LINE_WIDTH, LINE_THICKNESS, FIRST_LINE)})
		list.append({"name": "line_%db" % (i + 1), "center": Vector3(0, -LINE_THICKNESS / 2.0, b_z), "size": Vector3(LINE_WIDTH, LINE_THICKNESS, SECOND_LINE)})
	return list


static func build() -> Node3D:
	var level := LevelBuilder.new_level()
	var geometry := _group(level, "Geometry")
	var floor_from := START_Z
	for near in CROSSINGS:
		geometry.add_child(Ch4.slab(Vector3(0, -1, (floor_from + near) / 2.0), Vector3(WIDTH, 2, floor_from - near), "ch5.Smudge"))
		var glow := BoxMesh.new()
		glow.size = Vector3(WIDTH + 0.4, 0.2, CROSSING + 0.4)
		geometry.add_child(LevelBuilder.mesh_instance(glow, Looks.flat("ch4.Margin Red"), Vector3(0, -0.9, near - CROSSING / 2.0)))
		floor_from = near - CROSSING
	geometry.add_child(Ch4.slab(Vector3(0, -1, (floor_from + END_Z) / 2.0), Vector3(WIDTH, 2, floor_from - END_Z), "ch5.Smudge"))
	geometry.add_child(LevelBuilder.goal_flag(Vector3(3.0, 0, GOAL_Z)))

	for z in SPAWNS:
		level.game_state.checkpoints.append(LevelBuilder.spawns(0.0, z))
	var zones := _group(level, "Zones")
	for near in CROSSINGS:
		LevelBuilder.add_zone(level, zones, "lava", {"center": Vector3(0, -3.25, near - CROSSING / 2.0), "size": Vector3(WIDTH, 5.5, CROSSING)}, 0)
	LevelBuilder.add_zone(level, zones, "checkpoint", {"center": Vector3(0, 2, (AFTER_ROOM1 + SWAP_Z + SWAP_DEPTH / 2.0) / 2.0),
		"size": Vector3(WIDTH, 4, AFTER_ROOM1 - SWAP_Z - SWAP_DEPTH / 2.0)}, 1)
	LevelBuilder.add_zone(level, zones, "checkpoint", {"center": Vector3(0, 2, SPAWNS[2]), "size": Vector3(WIDTH, 4, 5.0)}, 2)
	LevelBuilder.add_zone(level, zones, "goal", {"center": Vector3(0, 1.75, GOAL_Z), "size": Vector3(WIDTH, 3.5, GOAL_DEPTH)}, 0)

	var drawn := _group(level, "Lines")
	var all_lines := []
	for l in lines():
		var line: Node3D = SketchLine.new(l["center"], l["size"])
		line.name = l["name"]
		drawn.add_child(line)
		level.by_name[l["name"]] = line
		all_lines.append(line)

	var swap: Node3D = Swap.new()
	swap.name = "Swap"
	swap.level = level
	swap.pad = AABB(Vector3(-WIDTH / 2.0, -0.5, SWAP_Z - SWAP_DEPTH / 2.0), Vector3(WIDTH, 3.0, SWAP_DEPTH))
	swap.lines = all_lines
	swap.refill = INK_SECOND_HALF
	level.add_child(swap)
	level.by_name["swap"] = swap
	for half in [-1.0, 1.0]:
		var pad := BoxMesh.new()
		pad.size = Vector3(WIDTH / 2.0, 0.04, SWAP_DEPTH)
		var pad_mi := LevelBuilder.mesh_instance(pad, Looks.flat("wren" if half < 0 else "ollie", 0.5), Vector3(half * WIDTH / 4.0, 0.02, SWAP_Z))
		pad_mi.add_child(Cue.new(Vector3(0, 1.0, 0), "wren" if half < 0 else "ollie"))
		swap.add_child(pad_mi)
	# Past both open floor edges (Ch4.OVERHANG), so nobody jumps round its ends.
	swap.wall = Ch4.slab(Vector3(0, 3, WALL_Z), Vector3(WIDTH + Ch4.OVERHANG * 2.0, 6, 0.4), "paper")
	swap.wall.name = "SwapWall"
	swap.add_child(swap.wall)

	var blank: Node3D = Blank.new()
	blank.name = "Blank"
	blank.level = level
	blank.swap = swap
	blank.start_z = BLANK_START_Z
	blank.trigger_z = BLANK_TRIGGER_Z
	blank.stop_z = GOAL_Z + GOAL_DEPTH / 2.0 + 2.0
	blank.lines = all_lines.slice(2)
	level.add_child(blank)
	level.by_name["blank"] = blank

	var pencil := PencilTool.new()
	pencil.drawings = all_lines
	var ink := InkTool.new(INK_FIRST_HALF)
	ink.drawings = all_lines
	LevelBuilder.add_players(level, {"p1": pencil, "p2": ink})
	return level


static func _group(level: Node3D, name: String) -> Node3D:
	var node := Node3D.new()
	node.name = name
	level.add_child(node)
	return node
