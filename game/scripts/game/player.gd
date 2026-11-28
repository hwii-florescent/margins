extends CharacterBody3D
## One player (Wren = "p1", Ollie = "p2"). Reads only its own `<id>_*` actions.
## Movement is relative to the level's forward axis (−Z), matching the fixed-yaw cameras.
## All gameplay time advances in _physics_process.

signal tool_used(target)

const RUN_SPEED := 5.5
const ACCELERATION := 40.0
const JUMP_VELOCITY := 6.5
const GRAVITY := 20.0
const GLIDE_FALL_SPEED := 2.0
const COYOTE_TIME := 0.12
const CAPSULE_RADIUS := 0.35
const CAPSULE_HEIGHT := 1.5

@export var player_id := "p1"

var tool: Node  ## CrayonTool or KazooTool, set by the level builder.
var facing := Vector3(0, 0, -1)
var standing_on: Node = null  ## The drawing under the player's feet, if any.
var _coyote := 0.0
var _jump_was_down := false
var _tool_was_down := false


func _ready() -> void:
	collision_layer = 2
	collision_mask = 1 | 2
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = CAPSULE_RADIUS
	capsule.height = CAPSULE_HEIGHT
	shape.shape = capsule
	shape.position.y = CAPSULE_HEIGHT / 2.0
	add_child(shape)


func _physics_process(delta: float) -> void:
	var input := Vector2(
		Input.get_action_strength(player_id + "_right") - Input.get_action_strength(player_id + "_left"),
		Input.get_action_strength(player_id + "_back") - Input.get_action_strength(player_id + "_forward"))
	if input.length() > 1.0:
		input = input.normalized()
	var wish := Vector3(input.x, 0.0, input.y)
	if wish.length() > 0.1:
		facing = wish.normalized()
	var target_velocity := wish * RUN_SPEED
	velocity.x = move_toward(velocity.x, target_velocity.x, ACCELERATION * delta)
	velocity.z = move_toward(velocity.z, target_velocity.z, ACCELERATION * delta)

	var jump_down := Input.is_action_pressed(player_id + "_jump")
	var jump_pressed := jump_down and not _jump_was_down
	_jump_was_down = jump_down

	if is_on_floor():
		_coyote = COYOTE_TIME
	else:
		_coyote = maxf(_coyote - delta, 0.0)
		velocity.y -= GRAVITY * delta
		if jump_down and velocity.y < -GLIDE_FALL_SPEED:
			velocity.y = -GLIDE_FALL_SPEED  # paper glide
	if jump_pressed and _coyote > 0.0:
		velocity.y = JUMP_VELOCITY
		_coyote = 0.0

	move_and_slide()
	_update_standing_on()

	var tool_down := Input.is_action_pressed(player_id + "_tool")
	if tool_down and not _tool_was_down and tool != null:
		tool_used.emit(tool.use(self))
	_tool_was_down = tool_down


func eye_position() -> Vector3:
	return global_position + Vector3.UP * 1.2


func teleport(position_: Vector3) -> void:
	global_position = position_
	velocity = Vector3.ZERO
	standing_on = null


func _update_standing_on() -> void:
	standing_on = null
	if not is_on_floor():
		return
	for i in get_slide_collision_count():
		var hit := get_slide_collision(i)
		if hit.get_normal().y > 0.7:
			var collider := hit.get_collider()
			if collider != null and collider.has_meta("drawing"):
				standing_on = collider.get_meta("drawing")
				return
