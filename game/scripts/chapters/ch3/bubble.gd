extends AnimatableBody3D
## One of Ollie's speech-bubble platforms: drifts slowly up and pops after LIFETIME. A POW! shove gives it
## sideways speed that bleeds off (DRAG), carrying anyone standing on it. Pooled by the Speech Bubbles tool.

const Parts = preload("res://scripts/chapters/ch2/parts.gd")
const Looks = preload("res://scripts/render/looks.gd")

const RADIUS := 1.0
const THICKNESS := 0.5
const RISE := 0.4         ## m/s
const LIFETIME := 6.0     ## s
const WARN := 1.2         ## last seconds before popping, it turns magenta
const DRAG := 0.8         ## 1/s, sideways speed decay

var active := false
var age := 0.0
var drift := Vector3.ZERO   ## sideways velocity from a POW!
var laden := false          ## holding a cannonball: it stops rising
var centre := Vector3.ZERO  ## where it is; kept here because a synced body reads back its old spot until the physics step
var _shape: CollisionShape3D
var _look: MeshInstance3D


func _init() -> void:
	sync_to_physics = true
	collision_layer = 1
	collision_mask = 0
	set_meta("drawing", self)
	_shape = CollisionShape3D.new()
	var c := CylinderShape3D.new()
	c.radius = RADIUS
	c.height = THICKNESS
	_shape.shape = c
	add_child(_shape)
	var s := SphereMesh.new()
	s.radius = RADIUS
	s.height = THICKNESS * 1.4
	_look = Parts.mesh(self, s, "paper")
	Parts.mesh(self, Parts.cylinder(0.12, 0.5), "paper", Vector3(0.6, -0.35, 0.4))
	_set_active(false)


func _ready() -> void:
	add_to_group("net_sync")


## Appears with its centre at `at` (top THICKNESS/2 above).
func spawn(at: Vector3) -> void:
	centre = at
	position = at
	laden = false
	age = 0.0
	drift = Vector3.ZERO
	_set_active(true)


func pop() -> void:
	_set_active(false)


func aim_point() -> Vector3:
	return centre


## POW!: shoved along `direction` (flat) with `speed`.
## A cannonball got caught inside: the bubble stops rising and starts a fresh lifetime.
func catch_load() -> void:
	laden = true
	age = 0.0


func powed(direction: Vector3, speed: float) -> void:
	if active:
		drift = direction * speed


func _set_active(on: bool) -> void:
	active = on
	visible = on
	_shape.disabled = not on
	if not on:
		centre = Vector3(0, -100, 0)   # parked out of the way
		position = centre


func _physics_process(delta: float) -> void:
	if not active:
		return
	age += delta
	if age >= LIFETIME:
		pop()
		return
	drift *= exp(-DRAG * delta)
	centre += drift * delta + (Vector3.ZERO if laden else Vector3.UP * RISE * delta)
	position = centre
	_look.material_override = Looks.toon("ch3.Process Magenta" if age > LIFETIME - WARN else "paper")


func net_get() -> Dictionary:
	return {"active": active, "age": age, "laden": laden}


func net_set(d: Dictionary) -> void:
	var on: bool = d.get("active", active)
	if on != active:
		var keep := global_position
		_set_active(on)
		if on:
			centre = keep
			global_position = keep
	age = d.get("age", age)
	laden = d.get("laden", laden)
