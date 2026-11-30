extends CharacterBody3D
## A heavy object (group "heavy", e.g. the attic trunk). Solid to players. It moves only while both
## players hold grab on it and walk the same way; one player alone can't budge it.

const Looks = preload("res://scripts/render/looks.gd")
const SPEED := 2.5       ## matches Player.HEAVY_SPEED, so holders stay in contact
const GRAVITY := 20.0
const SAME_WAY := 0.7    ## min dot between the two players' move directions

var size := Vector3(2.4, 0.8, 1.0)
const KILL_HEIGHT := -12.0  ## pushed off the world: back to where it started, so a room is never left unwinnable

var _holds := {}  ## player_id -> [physics frame, wish]
var _home := Vector3.ZERO


## Position is the center of the bottom face.
func _init(size_ := Vector3(2.4, 0.8, 1.0), look := "ch2.Kraft") -> void:
	size = size_
	add_to_group("heavy")
	add_to_group("net_sync")
	collision_layer = 1
	collision_mask = 1
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.position.y = size.y / 2.0
	add_child(shape)
	var mesh := BoxMesh.new()
	mesh.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = Looks.toon(look)
	mi.position.y = size.y / 2.0
	add_child(mi)
	# Both players' cues: it takes Wren (▲) and Ollie (●) together.
	var label := Label3D.new()
	label.text = "▲ ●"
	label.font_size = 64
	label.outline_size = 14
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.modulate = Palette.color("highlight")
	label.outline_modulate = Palette.color("graphite")
	label.position.y = size.y + 0.6
	add_child(label)


func _ready() -> void:
	_home = global_position


## Horizontal distance from `point` to this object's footprint.
func reach(point: Vector3) -> float:
	var local := point - global_position
	var dx := maxf(absf(local.x) - size.x / 2.0, 0.0)
	var dz := maxf(absf(local.z) - size.z / 2.0, 0.0)
	return Vector2(dx, dz).length()


func hold(player: Node, wish: Vector3) -> void:
	_holds[player.player_id] = [Engine.get_physics_frames(), wish]


## Wishes of the players holding it this frame (or last, whichever physics ran first).
func holders() -> Array:
	var now := Engine.get_physics_frames()
	var list := []
	for id in _holds:
		if _holds[id][0] >= now - 1:
			list.append(_holds[id][1])
	return list


func _physics_process(delta: float) -> void:
	var wishes := holders()
	var move := Vector3.ZERO
	if wishes.size() >= 2 and wishes.all(func(w): return w.length() > 0.3):
		if wishes[0].normalized().dot(wishes[1].normalized()) >= SAME_WAY:
			move = (wishes[0] + wishes[1]).normalized() * SPEED
	velocity.x = move.x
	velocity.z = move.z
	velocity.y -= GRAVITY * delta
	move_and_slide()
	if global_position.y < KILL_HEIGHT:
		velocity = Vector3.ZERO
		global_position = _home
