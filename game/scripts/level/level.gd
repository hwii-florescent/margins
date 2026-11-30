extends Node3D
## Root of a built chapter: players, drawings, zones and game state, wired together.

const KILL_HEIGHT := -12.0

var id := ""            ## registry id ("ch1", "prologue", ...), set by Registry.build
var title := ""         ## menu title, set by Registry.build
var result_text := ""   ## when set (e.g. a duel's winner), the results screen shows this instead of time/respawns
var players := {}       ## "p1" / "p2" -> player
var drawings: Array = []
var by_name := {}       ## drawing name -> drawing (e.g. "caterpillar_1", "bird", "cloud")
var flowers: Array = []
var game_state: Node
var _in_goal := {}


func wire_zone(zone: Area3D) -> void:
	match zone.kind:
		"lava":
			zone.player_entered.connect(game_state.respawn)
		"checkpoint":
			zone.player_entered.connect(func(_p): game_state.reach_checkpoint(zone.index))
		"goal":
			zone.player_entered.connect(_on_goal_entered)
			zone.player_exited.connect(func(p): _in_goal.erase(p.player_id))


func _on_goal_entered(player: Node) -> void:
	_in_goal[player.player_id] = true
	if _in_goal.size() == players.size():
		game_state.complete()


func _physics_process(_delta: float) -> void:
	for player in players.values():
		if player.global_position.y < KILL_HEIGHT:
			game_state.respawn(player)
