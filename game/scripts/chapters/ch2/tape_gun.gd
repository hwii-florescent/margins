extends "res://scripts/game/tool.gd"
## Wren's Tape Gun (Chapter 2): shoot an anchor ▲, then a second; a strip of tape stretches between them
## (see strip.gd for bridge / zipline / strap). Max 2 strips: a third removes the oldest.
## `drawings` holds the level's anchors. Aim assist reaches farther than the crayon's (RANGE).

signal taped(strip: Node)

const Strip = preload("res://scripts/chapters/ch2/strip.gd")

const MAX_STRIPS := 2
const RANGE := 18.0
const MAX_SIDE_ANGLE := deg_to_rad(65.0)

var strips: Array = []   ## the pool, Strip1..Strip2
var order: Array = []    ## strips in use, oldest first
var pending: Node3D = null


func _init() -> void:
	display_name = "Tape Gun"
	for i in MAX_STRIPS:
		var s: Node3D = Strip.new()
		s.name = "Strip%d" % (i + 1)
		add_child(s)
		strips.append(s)


func hud_text() -> String:
	return "Tape Gun\nStrips %d / %d%s" % [order.size(), MAX_STRIPS, "  ▲ 1 anchored" if pending != null else ""]


func level() -> Node:
	return get_parent().get_parent()


func level_players() -> Array:
	return level().players.values()


func current_target(player: Node) -> Node:
	return pick(player.eye_position(), player.facing, candidates(), RANGE, MAX_SIDE_ANGLE)


## Nearest valid candidate in a forward wedge (any height), scored by distance and side angle.
static func pick(origin: Vector3, facing: Vector3, list: Array, max_range: float, max_side: float) -> Node:
	var flat_facing := Vector3(facing.x, 0, facing.z).normalized()
	var best: Node = null
	var best_score := INF
	for c in list:
		if not c["valid"]:
			continue
		var to: Vector3 = c["position"] - origin
		if to.length() > max_range:
			continue
		var flat := Vector3(to.x, 0, to.z)
		var side := 0.0 if flat.length() < 1.5 else flat_facing.angle_to(flat.normalized())
		if side > max_side:
			continue
		var score := to.length() + side * 4.0
		if score < best_score:
			best_score = score
			best = c["target"]
	return best


func _is_valid(anchor: Node) -> bool:
	return anchor.has_method("is_available") and anchor.is_available()


func _apply(anchor: Node) -> void:
	if pending == null:
		pending = anchor
		anchor.pending = true
		return
	var first := pending
	first.pending = false
	pending = null
	var strip := _free_strip()
	strip.setup(first, anchor)
	order.append(strip)
	taped.emit(strip)


func _free_strip() -> Node3D:
	for s in strips:
		if s.kind == "":
			return s
	var oldest: Node3D = order.pop_front()
	oldest.clear()
	return oldest


## Scissors snipped a strip.
func cut(strip: Node) -> void:
	if strip in order:
		order.erase(strip)
		strip.clear()
