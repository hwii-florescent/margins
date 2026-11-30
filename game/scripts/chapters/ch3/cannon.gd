extends Node3D
## Return to sender: the pirate ship's cannon. Once a player is past `wake_z` it fires a cannonball along +Z
## every FIRE_INTERVAL. A flying ball sends a player it hits back to the checkpoint. A speech bubble in its
## path catches it (and stops rising, heavy); POWed back to within HIT_RANGE of the cannon, the caught ball sinks the ship (sunk).

signal sunk

const Parts = preload("res://scripts/chapters/ch2/parts.gd")

const FIRE_INTERVAL := 2.5
const BALL_SPEED := 6.0
const BALL_RANGE := 14.0
const HIT_PLAYER := 0.6     ## horizontal reach of a flying ball
const CATCH := 1.1          ## a bubble this close (horizontally) catches the ball
const HIT_RANGE := 1.5

var wake_z := 0.0
var level: Node = null      ## set by the builder (players, game_state)
var bubbles: Array = []     ## Ollie's bubble pool, set by the builder
var ball: Node3D
var ball_state := "idle"    ## idle / flying / caught
var carrier: Node3D = null
var is_sunk := false
var _timer := 0.0


func _init() -> void:
	Parts.mesh(self, Parts.cylinder(0.45, 1.4), "ch3.Key Black").rotation.x = PI / 2.0
	ball = Node3D.new()
	ball.name = "Ball"
	ball.top_level = true
	var s := SphereMesh.new()
	s.radius = 0.3
	s.height = 0.6
	Parts.mesh(ball, s, "ch3.Key Black")
	ball.visible = false
	add_child(ball)


func _ready() -> void:
	add_to_group("net_sync")
	ball.add_to_group("net_sync")


func _awake() -> bool:
	for p in level.players.values():
		if p.global_position.z < wake_z:
			return true
	return false


func _reset_ball() -> void:
	ball_state = "idle"
	carrier = null
	ball.visible = false
	_timer = 0.0


static func _near(a: Vector3, b: Vector3, flat: float, vertical: float) -> bool:
	return Vector2(a.x - b.x, a.z - b.z).length() <= flat and absf(a.y - b.y) <= vertical


func _physics_process(delta: float) -> void:
	if is_sunk:
		return
	match ball_state:
		"idle":
			if _awake():
				_timer += delta
				if _timer >= FIRE_INTERVAL:
					ball_state = "flying"
					ball.global_position = global_position + Vector3(0, 0, 0.8)
					ball.visible = true
		"flying":
			ball.global_position += Vector3(0, 0, BALL_SPEED * delta)
			for b in bubbles:
				if b.active and _near(b.aim_point(), ball.global_position, CATCH, 1.2):
					carrier = b
					b.catch_load()
					ball_state = "caught"
					return
			for p in level.players.values():
				if _near(p.global_position + Vector3.UP * 0.8, ball.global_position, HIT_PLAYER, 1.0):
					level.game_state.respawn(p)
			if ball.global_position.z - global_position.z > BALL_RANGE:
				_reset_ball()
		"caught":
			if not carrier.active:
				_reset_ball()
				return
			ball.global_position = carrier.aim_point() + Vector3.UP * 0.55
			if carrier.aim_point().z <= global_position.z + HIT_RANGE:
				carrier.pop()
				_reset_ball()
				is_sunk = true
				sunk.emit()


func net_get() -> Dictionary:
	return {"ball": ball_state, "sunk": is_sunk}


func net_set(d: Dictionary) -> void:
	ball_state = d.get("ball", ball_state)
	ball.visible = ball_state != "idle"
	if d.get("sunk", false) and not is_sunk:
		is_sunk = true
		sunk.emit()
