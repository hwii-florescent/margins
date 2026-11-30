extends Node3D
## An Eraser: a small blue-gray rubber block. It chases the nearest standing player on its floor
## and knocks them down on touch (player.knock_down()), then backs off for a moment.
## While any of its scare lamps shines it is afraid: it runs back to its burrow and hides there.
## Kinematic (no physics body), clamped to its room's floor rectangle. Deterministic: no randomness.

const SPEED := 2.0          ## m/s chasing; players run 5.5
const FLEE_SPEED := 4.0
const AGGRO := 20.0         ## chases players closer than this (its whole room)
const REACH := 0.75         ## horizontal touch distance
const COOLDOWN := 1.5       ## seconds it backs off after a knock-down
const SIZE := Vector3(0.8, 0.5, 0.5)
const Looks = preload("res://scripts/render/looks.gd")

var level: Node                 ## reads level.players
var home := Vector3.ZERO        ## burrow; floor height is home.y
var bounds := Rect2()           ## x/z rectangle it stays inside (position = (min x, min z))
var scare_lamps: Array = []
var knocks := 0
var _cooldown := 0.0
var _mesh: MeshInstance3D


func _init(level_: Node = null, home_: Vector3 = Vector3.ZERO, bounds_: Rect2 = Rect2(), lamps: Array = []) -> void:
	level = level_
	home = home_
	bounds = bounds_
	scare_lamps = lamps
	position = home_


func _ready() -> void:
	add_to_group("net_sync")
	_mesh = MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = SIZE
	_mesh.mesh = box
	_mesh.material_override = Looks.toon("ch5.Graphite Mid")
	_mesh.position.y = SIZE.y / 2.0
	add_child(_mesh)
	var sleeve := MeshInstance3D.new()
	var band := BoxMesh.new()
	band.size = Vector3(SIZE.x * 0.45, SIZE.y + 0.04, SIZE.z + 0.04)
	sleeve.mesh = band
	sleeve.material_override = Looks.toon("ch5.Non-Photo Blue")
	sleeve.position = Vector3(SIZE.x * 0.2, SIZE.y / 2.0, 0)
	_mesh.add_child(sleeve)


func is_scared() -> bool:
	return scare_lamps.any(func(l): return l.is_shining())


func _physics_process(delta: float) -> void:
	_mesh.scale = Vector3.ONE * (0.5 if is_scared() else 1.0)
	if is_scared():
		_move_toward(home, FLEE_SPEED * delta)
		return
	if _cooldown > 0.0:
		_cooldown -= delta
		_move_toward(home, SPEED * delta)
		return
	var target := _nearest_player()
	if target == null:
		_move_toward(home, SPEED * delta)
		return
	_move_toward(target.global_position, SPEED * delta)
	if _flat_distance(target.global_position) <= REACH:
		target.knock_down()
		knocks += 1
		_cooldown = COOLDOWN


func _nearest_player() -> Node:
	var best: Node = null
	var best_d := AGGRO
	for p in level.players.values():
		if p.downed or absf(p.global_position.y - home.y) > 1.5:
			continue
		var d := _flat_distance(p.global_position)
		if d < best_d:
			best_d = d
			best = p
	return best


func _flat_distance(to: Vector3) -> float:
	return Vector2(to.x - position.x, to.z - position.z).length()


func _move_toward(to: Vector3, step: float) -> void:
	var flat := Vector3(to.x, home.y, to.z)
	position = position.move_toward(flat, step)
	position.x = clampf(position.x, bounds.position.x, bounds.end.x)
	position.z = clampf(position.z, bounds.position.y, bounds.end.y)
	position.y = home.y
	var dir := flat - position
	if dir.length() > 0.05:
		rotation.y = atan2(-dir.x, -dir.z)


func net_get() -> Dictionary:
	return {"scared": is_scared()}


func net_set(d: Dictionary) -> void:
	if _mesh != null:
		_mesh.scale = Vector3.ONE * (0.5 if d["scared"] else 1.0)
