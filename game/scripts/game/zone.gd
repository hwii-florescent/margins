extends Area3D
## A trigger box for players: lava, checkpoint, or goal.

signal player_entered(player: Node)
signal player_exited(player: Node)

var kind := "lava"
var index := 0


func _init(kind_: String = "lava", size: Vector3 = Vector3.ONE, index_: int = 0) -> void:
	kind = kind_
	index = index_
	collision_layer = 0
	collision_mask = 2
	monitorable = false
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	add_child(shape)
	body_entered.connect(func(body): if body.has_method("teleport"): player_entered.emit(body))
	body_exited.connect(func(body): if body.has_method("teleport"): player_exited.emit(body))
