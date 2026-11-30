extends Node3D
## The giant tic-tac-toe board: 9 floor tiles, TILE metres square, centered on this node.
## On your turn, stand on a free tile and press your tool to claim it (Wren: orange X + ▲, Ollie: blue O + ●).
## A line or a full board ends the duel: the result and the running scoreboard go to level.result_text.

const Rules = preload("res://scripts/chapters/duels/tictactoe_rules.gd")
const Scoreboard = preload("res://scripts/core/scoreboard.gd")
const Looks = preload("res://scripts/render/looks.gd")

const TILE := 3.0

var level: Node3D
var rules := Rules.new()
var _marks: Array = []   ## per cell: {"p1": Node3D, "p2": Node3D}
var _turn_cue := {}      ## "p1"/"p2" -> Node3D floating over the board on that player's turn
var _seen_open := false  ## online client: a snapshot showed this duel still being played


func _init() -> void:
	add_to_group("net_sync")


func _ready() -> void:
	for i in 9:
		var tile := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(TILE - 0.2, 0.08, TILE - 0.2)
		tile.mesh = box
		tile.material_override = Looks.toon("paper" if i % 2 == 0 else "blank")
		tile.position = cell_center(i) + Vector3(0, 0.06, 0)
		tile.name = "Tile%d" % i
		add_child(tile)
		_marks.append({"p1": _x_mark(cell_center(i)), "p2": _o_mark(cell_center(i))})
	for id in ["p1", "p2"]:
		_turn_cue[id] = _sign(id, Vector3(0, 4.5, -TILE * 2.0), 2.0)
		add_child(_turn_cue[id])
	refresh()


## Local center of cell `i` (row = i / 3 runs along -Z, col = i % 3 along +X).
func cell_center(i: int) -> Vector3:
	return Vector3((i % 3 - 1) * TILE, 0, -(int(i / 3) - 1) * TILE)


## The cell a world position stands on, or -1 off the board.
func cell_at(world: Vector3) -> int:
	var p := to_local(world)
	var col := roundi(p.x / TILE) + 1
	var row := roundi(-p.z / TILE) + 1
	if col < 0 or col > 2 or row < 0 or row > 2:
		return -1
	return row * 3 + col


## Called by a player's chalk: claims the tile under them if the rules allow it.
func try_claim(player: Node) -> bool:
	if level.game_state.completed or not rules.claim(cell_at(player.global_position), player.player_id):
		return false
	refresh()
	var result := rules.result()
	if result != "":
		level.result_text = Scoreboard.finish("" if result == "draw" else result)
		level.game_state.complete()
	return true


func refresh() -> void:
	if _marks.is_empty():
		return
	for i in 9:
		for id in ["p1", "p2"]:
			_marks[i][id].visible = rules.cells[i] == id
	for id in _turn_cue:
		_turn_cue[id].visible = rules.turn == id and not rules.is_over()


func net_get() -> Dictionary:
	return {"cells": rules.cells.duplicate(), "turn": rules.turn}


func net_set(d: Dictionary) -> void:
	rules.cells = d["cells"].duplicate()
	rules.turn = d["turn"]
	refresh()
	# An online client saves the result to its own scoreboard too: once, and only for a duel it saw
	# being played (not one already over when it joined).
	var result := rules.result()
	if result == "":
		_seen_open = true
	elif _seen_open:
		_seen_open = false
		Scoreboard.finish("" if result == "draw" else result)


func _x_mark(at: Vector3) -> Node3D:
	var mark := Node3D.new()
	mark.position = at
	add_child(mark)
	for angle in [PI / 4.0, -PI / 4.0]:
		var bar := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.4, 0.25, TILE * 0.8)
		bar.mesh = box
		bar.material_override = Looks.toon("wren")
		bar.position.y = 0.2
		bar.rotation.y = angle
		mark.add_child(bar)
	mark.add_child(_sign("p1", Vector3(0, 1.6, 0), 1.0))
	return mark


func _o_mark(at: Vector3) -> Node3D:
	var mark := Node3D.new()
	mark.position = at
	add_child(mark)
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = TILE * 0.25
	torus.outer_radius = TILE * 0.38
	ring.mesh = torus
	ring.material_override = Looks.toon("ollie")
	ring.position.y = 0.2
	mark.add_child(ring)
	mark.add_child(_sign("p2", Vector3(0, 1.6, 0), 1.0))
	return mark


## Wren's ▲ (orange prism) or Ollie's ● (blue ball).
func _sign(id: String, at: Vector3, size: float) -> Node3D:
	var mi := MeshInstance3D.new()
	if id == "p1":
		var prism := PrismMesh.new()
		prism.size = Vector3(0.6, 0.55, 0.15) * size
		mi.mesh = prism
	else:
		var ball := SphereMesh.new()
		ball.radius = 0.28 * size
		ball.height = 0.56 * size
		mi.mesh = ball
	mi.material_override = Looks.flat("wren" if id == "p1" else "ollie")
	mi.position = at
	return mi
