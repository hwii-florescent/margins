extends Node3D
## The Blank: a white wall that appears behind the friends once one of them passes `trigger_z` and
## advances along −Z at SPEED, erasing every construction line it reaches. If it catches anyone
## (or someone falls and respawns behind it) the room resets: wall back and hidden, its lines back to
## blue, the ink back to what it was, both friends at the checkpoint.

const Looks = preload("res://scripts/render/looks.gd")

const SPEED := 1.0
const CATCH_MARGIN := 0.3

var level: Node3D
var swap: Node        ## to find the ink, whoever holds it
var start_z := 0.0    ## the wall's front when it appears
var trigger_z := 0.0
var stop_z := 0.0
var lines: Array = []
var front_z := 0.0
var running := false
var _ink_at_start := 0


func _ready() -> void:
	add_to_group("net_sync")
	add_to_group("room_restart")
	# The cameras always look along −Z from behind the players, so the wall is see-through (a white
	# haze once it's between a camera and its player) and the page behind it turns blank.
	var wall := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(10.6, 14.0, 1.0)
	wall.mesh = mesh
	wall.material_override = Looks.flat("blank", 0.4)
	wall.position = Vector3(0, 4.0, 0.5)
	add_child(wall)
	var erased := MeshInstance3D.new()
	var page := BoxMesh.new()
	page.size = Vector3(10.6, 0.1, 40.0)
	erased.mesh = page
	erased.material_override = Looks.flat("blank")
	erased.position = Vector3(0, 0.06, 20.0)
	add_child(erased)
	front_z = start_z
	_place()


func _physics_process(delta: float) -> void:
	if level == null:
		return
	if not running:
		for player in level.players.values():
			if player.global_position.z < trigger_z:
				start()
		return
	front_z = maxf(front_z - SPEED * delta, stop_z)
	_place()
	for line in lines:
		if not line.is_erased() and front_z < line.near_z():
			line.erase()
	for player in level.players.values():
		if player.global_position.z > front_z - CATCH_MARGIN:
			reset()
			return


func start() -> void:
	if running:
		return
	running = true
	front_z = start_z
	var ink_tool: Node = swap.ink_holder() if swap != null else null
	_ink_at_start = ink_tool.ink if ink_tool != null else 0
	_place()


func reset() -> void:
	_reset_room()
	for player in level.players.values():
		level.game_state.respawn(player)


## Restart from checkpoint (main) during the chase: the room goes back too; main moves the players.
func restart_room() -> void:
	if running:
		_reset_room()


func _reset_room() -> void:
	running = false
	front_z = start_z
	_place()
	for line in lines:
		line.reset()
	var ink_tool: Node = swap.ink_holder() if swap != null else null
	if ink_tool != null:
		ink_tool.ink = _ink_at_start


func _place() -> void:
	position = Vector3(0, 0, front_z)
	visible = running
