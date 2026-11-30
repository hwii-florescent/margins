extends RefCounted
## Chapter 6 · A New Page: The Shared Brush. Both ride a giant paintbrush through a blank white world.
## Room 1: Wren steers, Ollie paints two bridges. The swap point swaps the seats. Room 2: Ollie steers,
## Wren paints a hill and a cloud. The final stroke at the end needs both players holding RT together.
## Progress runs along -Z; the course is data (GROUNDS, SHAPES) the brush reads.

const LevelBuilder = preload("res://scripts/level/level_builder.gd")
const Looks = preload("res://scripts/render/looks.gd")
const Brush = preload("res://scripts/chapters/ch6/brush.gd")
const PaintShape = preload("res://scripts/chapters/ch6/paint_shape.gd")
const ShapeMarker = preload("res://scripts/chapters/ch6/shape_marker.gd")
const PaintTool = preload("res://scripts/chapters/ch6/paint_tool.gd")

const TRACK_WIDTH := 10.0
const START_Z := 0.0
const SWAP_Z := -42.0
const FINAL_Z := -78.0

## Always-solid white floors: z0 (near) .. z1 (far) at height y.
const GROUNDS := [
	{"z0": 4.0, "z1": -12.0, "y": 0.0},    # start
	{"z0": -20.0, "z1": -28.0, "y": 0.0},
	{"z0": -36.0, "z1": -48.0, "y": 0.0},  # swap point at SWAP_Z
	{"z0": -56.0, "z1": -62.0, "y": 3.0},  # hilltop
	{"z0": -70.0, "z1": -86.0, "y": 3.0},  # final stroke at FINAL_Z
]

## Blank shapes the painter brings back; each fills a gap in GROUNDS.
const SHAPES := [
	{"name": "bridge_1", "z0": -12.0, "z1": -20.0, "x": 0.0, "width": 4.0, "y0": 0.0, "y1": 0.0, "color_key": "ch6.Wash Rose"},
	{"name": "bridge_2", "z0": -28.0, "z1": -36.0, "x": 3.0, "width": 3.0, "y0": 0.0, "y1": 0.0, "color_key": "ch6.Wash Indigo"},
	{"name": "hill", "z0": -48.0, "z1": -56.0, "x": 0.0, "width": 8.0, "y0": 0.0, "y1": 3.0, "color_key": "ch6.Wash Sage"},
	{"name": "cloud", "z0": -62.0, "z1": -70.0, "x": -2.0, "width": 3.0, "y0": 3.0, "y1": 3.0, "color_key": "ch6.Wash Rose"},
]


static func build() -> Node3D:
	var level := LevelBuilder.new_level()

	var geometry := Node3D.new()
	geometry.name = "Geometry"
	level.add_child(geometry)
	var brush: Node3D = Brush.new()
	brush.name = "Brush"
	brush.level = level
	brush.swap_z = SWAP_Z
	brush.final_z = FINAL_Z
	brush.track_half_width = TRACK_WIDTH / 2.0
	for g in GROUNDS:
		var ground: Dictionary = g.duplicate()
		var box := BoxMesh.new()
		box.size = Vector3(TRACK_WIDTH, 2.0, g["z0"] - g["z1"])
		ground["mesh"] = LevelBuilder.mesh_instance(box, Looks.toon("blank"), Vector3(0, g["y"] - 1.0, (g["z0"] + g["z1"]) / 2.0))
		geometry.add_child(ground["mesh"])
		brush.grounds.append(ground)

	var drawings := Node3D.new()
	drawings.name = "Drawings"
	level.add_child(drawings)
	var markers := Node3D.new()
	markers.name = "Markers"
	level.add_child(markers)
	for data in SHAPES:
		var fields: Dictionary = data.duplicate()
		fields.erase("name")
		var shape: Node3D = PaintShape.new(fields)
		LevelBuilder.add_drawing(level, drawings, shape, data["name"])
		brush.shapes.append(shape)
		var marker: Node3D = ShapeMarker.new(shape, brush)
		marker.name = data["name"] + "_cue"
		markers.add_child(marker)
		shape.set_meta("marker", marker)

	# The blank canvas the final stroke paints: a big sun over the end of the course.
	var sun := CylinderMesh.new()
	sun.top_radius = 4.0
	sun.bottom_radius = 4.0
	sun.height = 0.3
	var sun_mi := LevelBuilder.mesh_instance(sun, Looks.flat("blankShadow", 0.45), Vector3(0, 10.0, -92.0))
	sun_mi.name = "Sun"
	sun_mi.rotation.x = PI / 2.0
	geometry.add_child(sun_mi)
	brush.stroke_done.connect(func(): sun_mi.material_override = Looks.toon("ch6.Gold Leaf"))
	var hint := Label3D.new()
	hint.name = "StrokeHint"
	hint.text = "FINAL STROKE\nBOTH hold RT"
	hint.font_size = 160
	hint.outline_size = 24
	hint.modulate = Palette.color("graphite")
	hint.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	hint.position = Vector3(0, 6.0, FINAL_Z - 6.0)
	geometry.add_child(hint)

	level.add_child(brush)
	brush.position = Vector3(0, 0, START_Z)
	# Seats at the start (Wren steers from the back) and after the swap point (Wren paints from the front).
	# The brush pins the riders to its seats every tick, so these only place them before the first one.
	level.game_state.checkpoints.append({"p1": Vector3(0, Brush.SEAT_HEIGHT, START_Z + Brush.BACK_SEAT), "p2": Vector3(0, Brush.SEAT_HEIGHT, START_Z + Brush.FRONT_SEAT)})
	level.game_state.checkpoints.append({"p1": Vector3(3, Brush.SEAT_HEIGHT, SWAP_Z + Brush.FRONT_SEAT), "p2": Vector3(3, Brush.SEAT_HEIGHT, SWAP_Z + Brush.BACK_SEAT)})

	var tools := {}
	for id in ["p1", "p2"]:
		var tool: Node = PaintTool.new()
		tool.brush = brush
		tool.drawings = brush.shapes
		tools[id] = tool
	LevelBuilder.add_players(level, tools)
	return level
