extends Node3D
## Two side-by-side hopscotch courts: Wren's (orange ▲) on the left, Ollie's (blue ●) on the right.
## Squares are raised blocks you can't walk up, numbered 1..COUNT along -Z with a chalk gap between them.
## Landing on your next square lights it; landing past it (a skipped square) sends you back to the start.
## Landing on your last square first wins. Runs after the players each physics tick.

const Rules = preload("res://scripts/chapters/duels/hopscotch_rules.gd")
const Scoreboard = preload("res://scripts/core/scoreboard.gd")
const Looks = preload("res://scripts/render/looks.gd")

const COUNT := 8
const COURT_X := {"p1": -2.5, "p2": 2.5}
const FIRST_Z := -2.0      ## center of square 1
const PITCH := 2.4         ## square to square
const DEPTH := 1.6         ## along Z; the chalk gap between squares is PITCH - DEPTH
const WIDTH := 2.4
const HEIGHT := 0.45       ## too tall to walk onto: every square takes a hop
const FOOT_SLACK := 0.35   ## the player's capsule radius: standing on the edge still counts

var level: Node3D
var rules := Rules.new(COUNT)
var _squares := {"p1": [], "p2": []}  ## MeshInstance3D per square, lit when landed in order
var _seen_open := false  ## online client: a snapshot showed this race still being run


func _init() -> void:
	add_to_group("net_sync")
	process_physics_priority = 10


func _ready() -> void:
	for id in COURT_X:
		for k in range(1, COUNT + 1):
			var body := StaticBody3D.new()
			body.name = "%s_square_%d" % [id, k]
			body.collision_layer = 1
			body.position = square_center(id, k) - Vector3(0, HEIGHT / 2.0, 0)
			var shape := CollisionShape3D.new()
			var box := BoxShape3D.new()
			box.size = Vector3(WIDTH, HEIGHT, DEPTH)
			shape.shape = box
			body.add_child(shape)
			var mi := MeshInstance3D.new()
			var mesh := BoxMesh.new()
			mesh.size = box.size
			mi.mesh = mesh
			body.add_child(mi)
			var number := Label3D.new()
			number.text = str(k)
			number.font_size = 180
			number.outline_size = 24
			number.modulate = Palette.color("wrenDeep" if id == "p1" else "ollie")
			number.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			number.position.y = HEIGHT / 2.0 + 0.5
			body.add_child(number)
			add_child(body)
			_squares[id].append(mi)
		var cue := MeshInstance3D.new()
		if id == "p1":
			var prism := PrismMesh.new()
			prism.size = Vector3(0.9, 0.8, 0.2)
			cue.mesh = prism
		else:
			var ball := SphereMesh.new()
			ball.radius = 0.4
			ball.height = 0.8
			cue.mesh = ball
		cue.material_override = Looks.flat("wren" if id == "p1" else "ollie")
		cue.position = square_center(id, COUNT) + Vector3(0, 2.0, -1.6)
		add_child(cue)
	refresh()


## Top center of square k (1..COUNT) of a court.
func square_center(id: String, k: int) -> Vector3:
	return Vector3(COURT_X[id], HEIGHT, FIRST_Z - (k - 1) * PITCH)


func start_position(id: String) -> Vector3:
	return Vector3(COURT_X[id], 0.1, 2.0)


## The square of `id`'s own court that the player is standing on top of, or 0.
func square_under(player: Node) -> int:
	if not player.is_on_floor():
		return 0
	var p: Vector3 = player.global_position
	var id: String = player.player_id
	if p.y < HEIGHT - 0.1 or absf(p.x - COURT_X[id]) > WIDTH / 2.0 + FOOT_SLACK:
		return 0
	var along := (FIRST_Z - p.z) / PITCH
	var k := roundi(along) + 1
	if k < 1 or k > COUNT or absf(along - (k - 1)) * PITCH > DEPTH / 2.0 + FOOT_SLACK:
		return 0
	return k


func _physics_process(_delta: float) -> void:
	if level == null or level.game_state.completed:
		return
	for id in level.players:
		var player: Node = level.players[id]
		var k := square_under(player)
		if k == 0:
			continue
		match rules.land(id, k):
			"skip":
				player.teleport(start_position(id))
				refresh()
			"next":
				refresh()
			"finish":
				refresh()
				level.result_text = Scoreboard.finish(id)
				level.game_state.complete()


func refresh() -> void:
	for id in _squares:
		for i in COUNT:
			var lit: bool = i < rules.progress[id]
			_squares[id][i].material_override = Looks.toon(("wren" if id == "p1" else "ollie") if lit else "paper")


func net_get() -> Dictionary:
	return {"progress": rules.progress.duplicate(), "winner": rules.winner}


func net_set(d: Dictionary) -> void:
	rules.progress = d["progress"].duplicate()
	rules.winner = d["winner"]
	refresh()
	# An online client saves the result to its own scoreboard too: once, and only for a race it saw run.
	if rules.winner == "":
		_seen_open = true
	elif _seen_open:
		_seen_open = false
		Scoreboard.finish(rules.winner)
