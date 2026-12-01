extends Node3D
## The swap pad (Chapter 5's story moment): when both friends stand on it they trade tools, Wren
## takes the Ink and Ollie the Pencil, the ink refills to `refill`, and the paper wall ahead lifts.
## One time only. Synced online: net_set replays the trade on the client.

const Looks = preload("res://scripts/render/looks.gd")

signal activated  ## the trade happened

var level: Node3D
var pad := AABB()       ## both players' feet inside it trigger the trade
var wall: StaticBody3D  ## blocks the way on until they trade
var lines: Array = []   ## every construction line (their cues follow the tools)
var refill := 2
var swapped := false


func _ready() -> void:
	add_to_group("net_sync")


func _physics_process(_delta: float) -> void:
	if swapped or level == null:
		return
	for player in level.players.values():
		if not pad.has_point(player.global_position):
			return
	swap()


func swap() -> void:
	if swapped:
		return
	swapped = true
	activated.emit()
	var wren: Node = level.players["p1"]
	var ollie: Node = level.players["p2"]
	var wren_tool: Node = wren.tool
	var ollie_tool: Node = ollie.tool
	wren.remove_child(wren_tool)
	ollie.remove_child(ollie_tool)
	wren.tool = ollie_tool
	ollie.tool = wren_tool
	wren.add_child(ollie_tool)
	ollie.add_child(wren_tool)
	var ink_tool := ink_holder()
	if ink_tool != null:
		ink_tool.ink = refill
	var pencil_who := "wren" if ink_tool == ollie.tool else "ollie"
	for line in lines:
		line.set_holders(pencil_who, "ollie" if pencil_who == "wren" else "wren")
	_apply()


## The Ink tool, whoever holds it.
func ink_holder() -> Node:
	for player in level.players.values():
		if player.tool != null and "ink" in player.tool:
			return player.tool
	return null


func _apply() -> void:
	if wall != null:
		wall.visible = not swapped
		wall.get_child(0).set_deferred("disabled", swapped)


func net_get() -> Dictionary:
	var ink_tool := ink_holder()
	return {"swapped": swapped, "ink": ink_tool.ink if ink_tool != null else 0}


func net_set(d: Dictionary) -> void:
	if d.get("swapped", false) and not swapped:
		swap()
	var ink_tool := ink_holder()
	if ink_tool != null:
		ink_tool.ink = d.get("ink", ink_tool.ink)
