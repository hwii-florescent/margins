extends Node3D
## One strip of Wren's tape between two anchors. Its kind follows from the anchors:
## to a strap anchor -> "strap" (holds a flap in place); level -> "bridge" (walkable tape);
## sloped -> "zipline": a trolley carries riders from the FIRST anchor shot to the second, then returns.
## Pooled by the Tape Gun; kind "" means unused. World space (its parent is the tool, a plain Node).

const Parts = preload("res://scripts/chapters/ch2/parts.gd")

const LEVEL_SLOPE := deg_to_rad(10.0)   ## at most this steep is a bridge, steeper is a zipline
const TROLLEY_SPEED := 6.0
const DEPART_DELAY := 0.8               ## after the first rider boards, so a partner can hop on too
const RETURN_DELAY := 1.5               ## empty at the far end this long, it rides back
const END_GAP := 1.2                    ## the trolley stops this far before the second anchor
const HANG := 0.25                      ## trolley top sits this far below the tape
const DECK_SIZE := Vector2(2.4, 0.2)    ## bridge width, thickness
const TROLLEY_SIZE := Vector3(2.6, 0.25, 2.0)

var kind := ""
var a: Node3D
var b: Node3D
var start := Vector3.ZERO
var end := Vector3.ZERO
var t := 0.0          ## trolley position along the tape, 0 = first anchor
var phase := "wait"   ## trolley: wait / go / arrived / return
var _timer := 0.0
var deck: StaticBody3D
var _deck_shape: CollisionShape3D
var _deck_mesh: MeshInstance3D
var trolley: AnimatableBody3D
var _trolley_shape: CollisionShape3D
var _trolley_mesh: MeshInstance3D
var _tape: MeshInstance3D


func _init() -> void:
	deck = StaticBody3D.new()
	deck.name = "Deck"
	deck.collision_layer = 1
	deck.set_meta("drawing", self)
	add_child(deck)
	_deck_shape = Parts.add_box_shape(deck, Vector3(DECK_SIZE.x, DECK_SIZE.y, 1.0), Vector3(0, -DECK_SIZE.y / 2.0, 0))
	_deck_mesh = Parts.mesh(deck, Parts.box(Vector3.ONE), "ch2.Packing Tape", Vector3(0, -DECK_SIZE.y / 2.0, 0))
	trolley = AnimatableBody3D.new()
	trolley.name = "Trolley"
	trolley.sync_to_physics = true
	trolley.collision_layer = 1
	trolley.collision_mask = 0
	trolley.set_meta("drawing", self)
	add_child(trolley)
	_trolley_shape = Parts.add_box_shape(trolley, TROLLEY_SIZE)
	_trolley_mesh = Parts.mesh(trolley, Parts.box(TROLLEY_SIZE), "ch2.Sticker Pink")
	_tape = Parts.mesh(self, Parts.box(Vector3.ONE), "ch2.Packing Tape")
	_apply_kind()


func _ready() -> void:
	add_to_group("net_sync")


func setup(first: Node3D, second: Node3D) -> void:
	a = first
	b = second
	a.strip = self
	b.strip = self
	start = a.global_position
	end = b.global_position
	var d := end - start
	var flat := Vector2(d.x, d.z).length()
	if a.strap_owner != null or b.strap_owner != null:
		kind = "strap"
		_strap_owner().strap(true)
	elif atan2(absf(d.y), flat) <= LEVEL_SLOPE:
		kind = "bridge"
		deck.global_transform = Transform3D(Basis.looking_at(d.normalized(), Vector3.UP), (start + end) / 2.0)
		(_deck_shape.shape as BoxShape3D).size = Vector3(DECK_SIZE.x, DECK_SIZE.y, d.length())
		_deck_mesh.scale = Vector3(DECK_SIZE.x, DECK_SIZE.y, d.length())
	else:
		kind = "zipline"
		t = 0.0
		phase = "wait"
		_timer = 0.0
		trolley.global_basis = Basis.looking_at(Vector3(d.x, 0, d.z).normalized(), Vector3.UP)
		_place_trolley()
	_apply_kind()
	_update_tape()


## Removes the strip (evicted as the oldest, or snipped by the scissors). A strap lets go of its flap.
func clear() -> void:
	if kind == "strap":
		_strap_owner().strap(false)
	if a != null:
		a.strip = null
	if b != null:
		b.strip = null
	a = null
	b = null
	kind = ""
	_apply_kind()


func aim_point() -> Vector3:
	return (start + end) / 2.0


func riders() -> int:
	var n := 0
	for p in get_parent().level_players():
		if p.standing_on == self:
			n += 1
	return n


func _strap_owner() -> Node:
	return a.strap_owner if a.strap_owner != null else b.strap_owner


func _apply_kind() -> void:
	visible = kind != ""
	_deck_shape.disabled = kind != "bridge"
	_deck_mesh.visible = kind == "bridge"
	_trolley_shape.disabled = kind != "zipline"
	_trolley_mesh.visible = kind == "zipline"


func _place_trolley() -> void:
	trolley.global_position = start.lerp(end, t) - Vector3(0, HANG + TROLLEY_SIZE.y / 2.0, 0)


func _process(_delta: float) -> void:
	if kind != "":
		_update_tape()


func _update_tape() -> void:
	if a == null:
		return
	var p0 := a.global_position
	var p1 := b.global_position
	if p0.distance_to(p1) < 0.01:
		return
	_tape.global_transform = Transform3D(Basis.looking_at((p1 - p0).normalized(), Vector3.UP if absf((p1 - p0).normalized().y) < 0.99 else Vector3.RIGHT), (p0 + p1) / 2.0)
	_tape.scale = Vector3(0.35, 0.05, p0.distance_to(p1))


func _physics_process(delta: float) -> void:
	if kind != "zipline":
		return
	var length := start.distance_to(end)
	var t_end := maxf(0.0, 1.0 - END_GAP / length)
	var step := TROLLEY_SPEED * delta / length
	var aboard := riders() > 0
	match phase:
		"wait":
			_timer = _timer + delta if aboard else 0.0
			if _timer >= DEPART_DELAY:
				phase = "go"
		"go":
			t = minf(t_end, t + step)
			if t >= t_end:
				phase = "arrived"
				_timer = 0.0
		"arrived":
			_timer = 0.0 if aboard else _timer + delta
			if _timer >= RETURN_DELAY:
				phase = "return"
		"return":
			t = maxf(0.0, t - step)
			if t <= 0.0:
				phase = "wait"
				_timer = 0.0
	_place_trolley()


func net_get() -> Dictionary:
	var level: Node = get_parent().level()
	return {"kind": kind, "a": str(level.get_path_to(a)) if a != null else "", "b": str(level.get_path_to(b)) if b != null else "",
		"t": t, "phase": phase}


func net_set(d: Dictionary) -> void:
	var level: Node = get_parent().level()
	var want_a: String = d.get("a", "")
	var have_a := str(level.get_path_to(a)) if a != null else ""
	var have_b := str(level.get_path_to(b)) if b != null else ""
	if want_a != have_a or d.get("b", "") != have_b:
		if kind != "":
			clear()
		if want_a != "":
			setup(level.get_node(want_a), level.get_node(d["b"]))
	t = d.get("t", t)
	phase = d.get("phase", phase)
	if kind == "zipline":
		_place_trolley()
