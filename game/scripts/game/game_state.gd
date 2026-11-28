extends Node
## Chapter progress: active checkpoint, respawns, play time, completion.

signal respawned(player: Node)
signal checkpoint_reached(index: int)
signal chapter_completed

var checkpoints: Array = []  ## Per index: {"p1": Vector3, "p2": Vector3}
var checkpoint := 0
var respawns := 0
var elapsed := 0.0
var completed := false


func _physics_process(delta: float) -> void:
	if not completed:
		elapsed += delta


func reach_checkpoint(index: int) -> void:
	if index > checkpoint:
		checkpoint = index
		checkpoint_reached.emit(index)


func respawn(player: Node) -> void:
	player.teleport(checkpoints[checkpoint][player.player_id])
	respawns += 1
	respawned.emit(player)


func complete() -> void:
	if not completed:
		completed = true
		chapter_completed.emit()
