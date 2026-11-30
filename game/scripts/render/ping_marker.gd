extends Node3D
## A player's ping: a marker at the aimed point that both screens see for LIFETIME seconds.
## Wren pings with an orange ▲, Ollie with a blue ●. One per player: a new ping moves it.
## Lives under its player with top_level, so it keeps a stable node path for the net layer.

const Looks = preload("res://scripts/render/looks.gd")
const LIFETIME := 3.0

var player_id := "p1"
var time_left := 0.0
var _symbol: Node3D
var _t := 0.0


func _init(player_id_ := "p1") -> void:
	player_id = player_id_
	top_level = true
	visible = false
	add_to_group("net_sync")


func _ready() -> void:
	var wren := player_id == "p1"
	var key := "wren" if wren else "ollie"
	_symbol = Node3D.new()
	add_child(_symbol)
	var shape: Mesh
	if wren:
		var prism := PrismMesh.new()
		prism.size = Vector3(0.6, 0.55, 0.14)
		shape = prism
	else:
		var ball := SphereMesh.new()
		ball.radius = 0.28
		ball.height = 0.56
		shape = ball
	var mi := MeshInstance3D.new()
	mi.mesh = shape
	mi.material_override = Looks.flat(key)
	mi.position.y = 1.2
	_symbol.add_child(mi)
	var pole := CylinderMesh.new()
	pole.top_radius = 0.03
	pole.bottom_radius = 0.03
	pole.height = 0.9
	var pole_mi := MeshInstance3D.new()
	pole_mi.mesh = pole
	pole_mi.material_override = Looks.flat(key)
	pole_mi.position.y = 0.45
	add_child(pole_mi)
	var ring := TorusMesh.new()
	ring.inner_radius = 0.35
	ring.outer_radius = 0.5
	var ring_mi := MeshInstance3D.new()
	ring_mi.mesh = ring
	ring_mi.material_override = Looks.flat(key)
	add_child(ring_mi)
	var label := Label3D.new()  # drawn through walls so the partner always finds it
	label.text = "▲" if wren else "●"
	label.font_size = 96
	label.outline_size = 18
	label.modulate = Palette.color(key)
	label.outline_modulate = Palette.color("paper")
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.position.y = 1.9
	add_child(label)


func show_at(point: Vector3) -> void:
	global_position = point
	time_left = LIFETIME
	visible = true


func _physics_process(delta: float) -> void:
	if time_left > 0.0:
		time_left = maxf(time_left - delta, 0.0)
		visible = time_left > 0.0


func _process(delta: float) -> void:
	_t += delta
	if _symbol != null:
		_symbol.rotation.y += delta * 2.0
		_symbol.position.y = sin(_t * 4.0) * 0.08
