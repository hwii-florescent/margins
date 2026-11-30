extends Node3D
## Ollie's blue dashed "cut here" line with a ● cue. The scissors cut it once; owners listen to was_cut.
## The dashes run along local X, `width` long.

signal was_cut

const Parts = preload("res://scripts/chapters/ch2/parts.gd")

var width := 3.0
var is_cut := false
var _ring: MeshInstance3D


func _init(width_ := 3.0) -> void:
	width = width_


func _ready() -> void:
	add_to_group("net_sync")
	var dashes := int(width / 0.5)
	for i in dashes:
		Parts.mesh(self, Parts.box(Vector3(0.28, 0.07, 0.07)), "ollie", Vector3(-width / 2.0 + 0.25 + i * 0.5, 0, 0), true)
	var c := Parts.cue(self, "ollie", 0.7)
	_ring = c[1]
	set_meta("marker", self)


func aim_point() -> Vector3:
	return global_position


func set_highlight(on: bool) -> void:
	_ring.visible = on


func cut() -> void:
	if is_cut:
		return
	is_cut = true
	visible = false
	was_cut.emit()


func net_get() -> Dictionary:
	return {"cut": is_cut}


func net_set(d: Dictionary) -> void:
	if d.get("cut", false):
		cut()
