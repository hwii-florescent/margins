extends Node3D
## A tape anchor, Wren's ▲. The Tape Gun stretches a strip between two of them; each holds one strip.
## With a strap_owner (a cut flap), a strip to it is a strap that pulls the owner into place.
## Disabled anchors (a counterweight crate still hanging) can't be shot.

const Parts = preload("res://scripts/chapters/ch2/parts.gd")

var enabled := true
var strip: Node = null
var pending := false   ## shot first, waiting for the second anchor
var strap_owner: Node = null
var _cue: MeshInstance3D
var _ring: MeshInstance3D


func _ready() -> void:
	add_to_group("net_sync")
	Parts.mesh(self, Parts.cylinder(0.14, 0.3), "wrenDeep")
	var c := Parts.cue(self, "wren", 0.9)
	_cue = c[0]
	_ring = c[1]
	set_meta("marker", self)


func is_available() -> bool:
	return enabled and strip == null and not pending and (strap_owner == null or strap_owner.can_strap())


func aim_point() -> Vector3:
	return global_position


func set_highlight(on: bool) -> void:
	_ring.visible = on


func _process(delta: float) -> void:
	_cue.visible = pending or is_available()
	_cue.rotation.y += delta * 1.5
	_cue.scale = Vector3.ONE * (1.6 if pending else 1.0)


func net_get() -> Dictionary:
	return {"pending": pending, "enabled": enabled}


func net_set(d: Dictionary) -> void:
	pending = d.get("pending", pending)
	enabled = d.get("enabled", enabled)
