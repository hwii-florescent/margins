extends Node3D
## The crayon rocket set piece. Both players step onto its deck at the pad; it launches and flies a
## fixed path through RING count rings. Before each ring, one missing part (fin, fin, nose) shows a
## dotted outline: Wren colors it in (it locks in for good), then the booster wakes up for Ollie
## (blue ● Zzz); Ollie's toot fires it. Reaching a ring with the booster not firing is a miss: the
## rocket returns to the pad and both players respawn at the set piece checkpoint. No game over.
## While flying, both players are held in their seats (they can still use their tools).
## The node's origin is the top center of the deck. Online: group "net_sync" + net_get/net_set.

signal ring_passed(index: int)
signal missed(index: int)
signal landed

const SPEED := 6.5        ## m/s along the path
const BOARD_TIME := 0.5   ## both aboard this long before liftoff
const SEATS := {"p1": Vector3(-0.6, 0.05, 1.0), "p2": Vector3(0.6, 0.05, 1.0)}
const PART_OFFSETS := {"fin_left": Vector3(-1.5, -1.4, 2.0), "fin_right": Vector3(1.5, -1.4, 2.0),
	"nose": Vector3(0, -1.4, -3.4), "booster": Vector3(0, -1.4, 3.2)}
const Looks = preload("res://scripts/render/looks.gd")

enum Phase { WAITING, FLYING, LANDED }

var level: Node
var path: Array = []      ## deck positions: pad, each ring, landing
var deck_size := Vector3(3.2, 0.3, 5.0)
var parts: Array = []     ## one per ring, in ring order
var booster: Node
var phase := Phase.WAITING
var leg := 0              ## flying from path[leg] to path[leg + 1]; leg i ends at ring i (until the landing)
var misses := 0
var _board := 0.0
var _deck: AnimatableBody3D
var _deck_shape: CollisionShape3D
var _rings: Array = []    ## MeshInstance3D per ring


func _init(level_: Node = null, path_: Array = [], deck_size_ := Vector3(3.2, 0.3, 5.0)) -> void:
	level = level_
	path = path_
	deck_size = deck_size_
	process_physics_priority = 10  # after the players, so seating wins over their own movement


func _ready() -> void:
	add_to_group("net_sync")
	position = path[0]
	_deck = AnimatableBody3D.new()
	_deck.sync_to_physics = false
	_deck.collision_layer = 1
	_deck.collision_mask = 0
	add_child(_deck)
	_deck_shape = CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = deck_size
	_deck_shape.shape = box
	_deck_shape.position.y = -deck_size.y / 2.0
	_deck.add_child(_deck_shape)
	var plank := BoxMesh.new()
	plank.size = deck_size
	_deck.add_child(_mesh(plank, Looks.toon("ch1.Construction Cream"), Vector3(0, -deck_size.y / 2.0, 0)))
	var hull := CylinderMesh.new()
	hull.top_radius = 1.2
	hull.bottom_radius = 1.2
	hull.height = 5.6
	var hull_mi := _mesh(hull, Looks.toon("ch1.Apple Red"), Vector3(0, -1.4, 0))
	hull_mi.rotation.x = PI / 2.0
	_deck.add_child(hull_mi)
	for side in [-1.0, 1.0]:
		var rail := BoxMesh.new()
		rail.size = Vector3(0.12, 0.5, deck_size.z)
		_deck.add_child(_mesh(rail, Looks.toon("graphite"), Vector3(side * deck_size.x / 2.0, 0.25, 0)))
	for i in range(1, path.size() - 1):
		var torus := TorusMesh.new()
		torus.inner_radius = 3.4
		torus.outer_radius = 3.8
		var ring := _mesh(torus, Looks.flat("highlight"), path[i] + Vector3(0, -0.8, 0))
		ring.rotation.x = PI / 2.0
		ring.top_level = true
		add_child(ring)
		ring.global_position = path[i] + Vector3(0, -0.8, 0)
		_rings.append(ring)
	_reset_parts()


func ring_count() -> int:
	return path.size() - 2


func is_aboard(player: Node) -> bool:
	var local: Vector3 = player.global_position - global_position
	return not player.downed and absf(local.x) < deck_size.x / 2.0 and absf(local.z) < deck_size.z / 2.0 \
		and local.y > -0.3 and local.y < 0.8


## The part Wren must color before the next ring, or null (landing leg, not flying).
func current_part() -> Node:
	if phase == Phase.FLYING and leg < parts.size():
		return parts[leg]
	return null


func _physics_process(delta: float) -> void:
	match phase:
		Phase.WAITING:
			var both: bool = level.players.size() == 2 and level.players.values().all(func(p): return is_aboard(p))
			_board = _board + delta if both else 0.0
			if _board >= BOARD_TIME:
				_launch()
		Phase.FLYING:
			_fly(delta)
	_place_parts()


func _launch() -> void:
	phase = Phase.FLYING
	leg = 0
	_deck_shape.disabled = true
	parts[0].enabled = true


func _fly(delta: float) -> void:
	# Wren's colored part locks in and hands over to Ollie's booster.
	var part := current_part()
	if part != null and part.enabled and not part.is_outline():
		part.enabled = false
		booster.enabled = true
	var target: Vector3 = path[leg + 1]
	position = position.move_toward(target, SPEED * delta)
	_seat_players()
	if not position.is_equal_approx(target):
		return
	if leg < ring_count():
		if not booster.is_firing():
			_miss()
			return
		booster.settle()
		booster.enabled = false
		_rings[leg].material_override = Looks.flat("ch1.Grass Crayon")
		ring_passed.emit(leg)
		leg += 1
		if leg < parts.size():
			parts[leg].enabled = true
	else:
		phase = Phase.LANDED
		_deck_shape.disabled = false
		_seat_players()
		landed.emit()


func _seat_players() -> void:
	for id in level.players:
		level.players[id].teleport(global_position + SEATS[id])


func _miss() -> void:
	var index := leg
	misses += 1
	position = path[0]
	phase = Phase.WAITING
	_board = 0.0
	_deck_shape.disabled = false
	_reset_parts()
	for p in level.players.values():
		level.game_state.respawn(p)
	missed.emit(index)


func _reset_parts() -> void:
	leg = 0
	for part in parts:
		if not part.is_outline():
			part.fade()
		part.enabled = false
	if booster != null:
		booster.settle()
		booster.enabled = false
	for ring in _rings:
		ring.material_override = Looks.flat("highlight")


func _place_parts() -> void:
	var names := ["fin_left", "fin_right", "nose"]
	for i in parts.size():
		parts[i].global_position = global_position + PART_OFFSETS[names[i]]
	if booster != null:
		booster.global_position = global_position + PART_OFFSETS["booster"]


func net_get() -> Dictionary:
	return {"phase": phase, "leg": leg}


func net_set(d: Dictionary) -> void:
	phase = d["phase"]
	leg = d["leg"]
	for i in _rings.size():
		var passed := phase == Phase.LANDED or i < leg
		_rings[i].material_override = Looks.flat("ch1.Grass Crayon" if passed else "highlight")


func _mesh(mesh: Mesh, material: Material, offset: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = material
	mi.position = offset
	return mi
