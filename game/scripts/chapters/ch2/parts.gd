extends RefCounted
## Gray-box helpers shared by the Chapter 2 and 3 pieces: meshes, solid slabs and the ▲/● cues.

const Looks = preload("res://scripts/render/looks.gd")

## A wall or gate that spans a floor runs this far past each open side edge, out over the void, so no one can
## jump around its end: going out past it and back in is about 2 x (4 m + the capsule), well past a solo jump.
const EDGE_WING := 4.0


static func box(size: Vector3) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = size
	return m


static func cylinder(radius: float, height: float) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = radius
	m.bottom_radius = radius
	m.height = height
	return m


static func mesh(parent: Node, mesh_: Mesh, key: String, position := Vector3.ZERO, flat := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh_
	mi.material_override = Looks.flat(key) if flat else Looks.toon(key)
	mi.position = position
	parent.add_child(mi)
	return mi


static func add_box_shape(body: CollisionObject3D, size: Vector3, offset := Vector3.ZERO) -> CollisionShape3D:
	var shape := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = size
	shape.shape = b
	shape.position = offset
	body.add_child(shape)
	return shape


## A solid box of level geometry (collision layer 1) in palette color `key`.
static func slab(center: Vector3, size: Vector3, key: String) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = center
	body.collision_layer = 1
	add_box_shape(body, size)
	mesh(body, box(size), key)
	return body


## Floating cue `height` above `parent`: ▲ for Wren ("wren") or ● for Ollie ("ollie"), plus the hidden
## yellow ring that marks a tool's current target. Returns [cue, ring].
static func cue(parent: Node3D, who: String, height := 1.0) -> Array:
	var shape: Mesh
	if who == "wren":
		var p := PrismMesh.new()
		p.size = Vector3(0.5, 0.45, 0.12)
		shape = p
	else:
		var s := SphereMesh.new()
		s.radius = 0.2
		s.height = 0.4
		shape = s
	var c := mesh(parent, shape, who, Vector3(0, height, 0), true)
	var t := TorusMesh.new()
	t.inner_radius = 0.45
	t.outer_radius = 0.6
	var ring := mesh(parent, t, "highlight", Vector3(0, height, 0), true)
	ring.visible = false
	return [c, ring]
