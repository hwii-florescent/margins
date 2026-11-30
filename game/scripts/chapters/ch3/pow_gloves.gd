extends "res://scripts/game/tool.gd"
## Wren's POW! Gloves (Chapter 3): hold the tool button to charge (CHARGE_TIME to full), release to punch a
## shockwave straight ahead. Everything in its line (a corridor HALF_WIDTH to each side, VERTICAL up or down
## from her chest, out to reach()) gets powed(direction, speed): bubbles fly, bells ring.
## `drawings` holds the targets (bells, Ollie's bubbles).

signal punched(charge: float, hits: Array)

const Parts = preload("res://scripts/chapters/ch2/parts.gd")

const CHARGE_TIME := 1.0
const MIN_REACH := 3.0
const MAX_REACH := 8.0
const HALF_WIDTH := 1.5
const VERTICAL := 1.0
const CHEST := 0.9
const MIN_SPEED := 4.0
const MAX_SPEED := 14.0

var charge := 0.0
var charging := false
var _player: Node = null
var _label: Label3D
var _label_time := 0.0


func _init() -> void:
	display_name = "POW! Gloves"
	_label = Label3D.new()
	_label.name = "PowLabel"
	_label.text = "POW!"
	_label.font_size = 160
	_label.outline_size = 24
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.no_depth_test = true
	_label.visible = false
	add_child(_label)


func _ready() -> void:
	_label.modulate = Palette.color("ch3.Process Yellow")
	_label.outline_modulate = Palette.color("ch3.Key Black")


func hud_text() -> String:
	return "POW! Gloves\n%s" % ("Charge %d%%" % roundi(charge * 100.0) if charging else "Hold to charge")


static func reach(charge_: float) -> float:
	return lerpf(MIN_REACH, MAX_REACH, charge_)


static func speed(charge_: float) -> float:
	return lerpf(MIN_SPEED, MAX_SPEED, charge_)


func use(player: Node) -> Node:
	_player = player
	charging = true
	charge = 0.0
	return null


## The first target the punch would hit at full charge (for the yellow target ring).
func current_target(player: Node) -> Node:
	var hits := in_line(player, MAX_REACH)
	return hits[0] if not hits.is_empty() else null


func in_line(player: Node, max_reach: float) -> Array:
	var origin: Vector3 = player.global_position + Vector3.UP * CHEST
	var dir := Vector3(player.facing.x, 0, player.facing.z).normalized()
	var hits := []
	for target in drawings:
		if "active" in target and not target.active:
			continue
		var rel: Vector3 = target.aim_point() - origin
		var along := rel.dot(dir)
		var side := Vector3(rel.x, 0, rel.z) - dir * along
		if along >= -0.3 and along <= max_reach and side.length() <= HALF_WIDTH and absf(rel.y) <= VERTICAL:
			hits.append(target)
	hits.sort_custom(func(p, q): return (p.aim_point() - origin).length() < (q.aim_point() - origin).length())
	return hits


func _physics_process(delta: float) -> void:
	if _label.visible:
		_label_time -= delta
		_label.visible = _label_time > 0.0
	if not charging:
		return
	if Input.is_action_pressed(_player.player_id + "_tool") and not _player.downed:
		charge = minf(1.0, charge + delta / CHARGE_TIME)
		return
	charging = false
	var dir := Vector3(_player.facing.x, 0, _player.facing.z).normalized()
	var hits := in_line(_player, reach(charge))
	for target in hits:
		target.powed(dir, speed(charge))
	_label.global_position = _player.global_position + dir * 1.5 + Vector3.UP * 1.6
	_label.visible = true
	_label_time = 0.4
	punched.emit(charge, hits)
