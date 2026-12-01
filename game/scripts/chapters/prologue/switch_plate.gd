extends Node3D
## A floor switch: the first player to step on it switches `target` (a lit_body) on for good.

const Looks = preload("res://scripts/render/looks.gd")
const RANGE := 0.9

signal activated  ## stepped on (once)

var target: Node = null
var pressed := false
var _top: MeshInstance3D


func _init(target_: Node = null) -> void:
	target = target_
	add_to_group("net_sync")


func _ready() -> void:
	var disc := CylinderMesh.new()
	disc.top_radius = 0.7
	disc.bottom_radius = 0.7
	disc.height = 0.12
	_top = MeshInstance3D.new()
	_top.mesh = disc
	_top.position.y = 0.06
	add_child(_top)
	_refresh()


func _physics_process(_delta: float) -> void:
	if pressed:
		return
	for p in get_tree().get_nodes_in_group("players"):
		var to: Vector3 = p.global_position - global_position
		if Vector2(to.x, to.z).length() <= RANGE and absf(to.y) < 0.6:
			pressed = true
			activated.emit()
			if target != null:
				target.set_solid(true)
			_refresh()
			return


func _refresh() -> void:
	_top.material_override = Looks.flat("graphite" if pressed else "highlight")
	_top.position.y = 0.0 if pressed else 0.06


func net_get() -> Dictionary:
	return {"pressed": pressed}


func net_set(d: Dictionary) -> void:
	pressed = d.get("pressed", pressed)
	_refresh()
