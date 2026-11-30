extends "res://scripts/game/tool.gd"
## The Pencil (Chapter 5; Wren's first, Ollie's after the swap): trace a blue construction line
## and it becomes a solid sketch for SKETCH_TIME seconds, then fades. The pencil keeps ONE sketch:
## tracing a new line fades the last one. You can only trace standing on solid ground or ink, never
## mid-air or on a sketch, so the pencil alone can't walk itself across a gap.

const SKETCH_TIME := 5.0

var active: Node = null  ## the one sketch this pencil keeps


func _init() -> void:
	display_name = "Pencil"


func hud_text() -> String:
	return "Pencil\nSketch lasts %d s" % int(SKETCH_TIME)


## Standing still on the ground or on ink (not mid-air, not on a sketch).
func can_trace(player: Node) -> bool:
	if not player.is_on_floor():
		return false
	var under: Node = player.standing_on
	return under == null or not under.has_method("is_sketched") or not under.is_sketched()


func current_target(player: Node) -> Node:
	return super(player) if can_trace(player) else null


func _is_valid(line: Node) -> bool:
	return line.is_line()


func _apply(line: Node) -> void:
	if active != null and is_instance_valid(active) and active != line:
		active.fade()
	line.sketch(SKETCH_TIME)
	active = line


func _process(_delta: float) -> void:
	_highlight(self)


## Rings the holder's current target among `tool.drawings` (Chapter 5 lines aren't level.drawings).
static func _highlight(tool: Node) -> void:
	var player := tool.get_parent()
	if player == null or not player.has_method("eye_position"):
		return
	var target: Node = tool.current_target(player)
	for line in tool.drawings:
		line.cue.set_highlight(line == target)
