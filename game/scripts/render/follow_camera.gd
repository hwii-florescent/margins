extends Camera3D
## Third-person orbit camera for one player. It circles the character at a fixed distance: full 360°
## turn, pitch clamped to a comfortable range, and a spring arm (sphere cast against the world) that
## pulls it in front of walls and floors. Each player turns their own camera: right stick on their own
## pad, look keys, and for Wren on the keyboard the mouse (click the game to capture it; Esc releases it,
## handled by main.gd so that press does nothing else). Online, `controls` hands every local look control
## to the one local player's camera and none to the remote player's. Every frame it writes `camera_yaw` to the player, so movement follows the view.
## Visual only, so it runs in _process. `camera_yaw` / `camera_pitch` are plain properties (online sync).
## When a wall pulls the arm under FADE_ARM, its own character turns see-through on this view only.

const PIVOT_HEIGHT := 1.2  ## orbit center above the feet
const DISTANCE := 7.2
const DEFAULT_PITCH := deg_to_rad(22.0)  ## arm angle above the horizon (positive = camera above the pivot)
const MIN_PITCH := deg_to_rad(-10.0)
const MAX_PITCH := deg_to_rad(65.0)
const VIEW_TILT := deg_to_rad(9.0)  ## looks this far above the pivot: player low in frame, the way ahead visible
const TURN_SPEED := 3.0  ## rad/s at full stick or key
const PITCH_SPEED := 1.8
const MOUSE_SENSITIVITY := 0.004  ## rad per pixel
const ARM_RADIUS := 0.3
const ARM_MARGIN := 0.1
const MIN_ARM := 0.6
const FOLLOW_RATE := 8.0
const EXTEND_RATE := 4.0  ## the arm shortens at once and grows back smoothly
const FADE_ARM := 1.2  ## arm shorter than this: the character fades on this camera's view only
## Render layer only that player's camera sees (its character's see-through copy while faded).
const VIEW_LAYER := {"p1": 1 << 18, "p2": 1 << 19}

var target: Node3D
var camera_yaw := 0.0  ## radians; 0 = looking along −Z, positive turns left
var camera_pitch := DEFAULT_PITCH
var arm_length := DISTANCE
var require_capture := true  ## false: uncaptured mouse motion turns the camera too (headless tests)
## Whose local controls turn this camera: "own" (its player's look keys / pad, and the mouse for a
## keyboard Wren), "all" (an online client: every local look control and the mouse are its one
## player's) or "none" (the remote player's camera online: its angles arrive over the network).
var controls := "own"
## Whether the game holds the mouse. Kept here because Input.mouse_mode can't be read back headless.
static var mouse_captured := false
var _pivot := Vector3.ZERO
var _arm_shape := SphereShape3D.new()


func _ready() -> void:
	fov = 62.0
	_arm_shape.radius = ARM_RADIUS
	get_tree().root.window_input.connect(_on_window_input)
	snap()


## Jumps behind the target looking along −Z (new level).
func snap() -> void:
	camera_yaw = 0.0
	camera_pitch = DEFAULT_PITCH
	if target == null or not is_inside_tree():
		return
	_pivot = _pivot_target()
	arm_length = _arm_reach()
	_place()


func _process(delta: float) -> void:
	if target == null or not is_instance_valid(target):
		return
	var ids: Array = {"own": [target.player_id], "all": ["p1", "p2"]}.get(controls, [])
	turn(_axis(ids, "look_left", "look_right") * TURN_SPEED * delta,
		_axis(ids, "look_down", "look_up") * PITCH_SPEED * delta)
	_pivot = _pivot.lerp(_pivot_target(), 1.0 - exp(-FOLLOW_RATE * delta))
	var reach := _arm_reach()
	arm_length = reach if reach < arm_length else lerpf(arm_length, reach, 1.0 - exp(-EXTEND_RATE * delta))
	_place()


## Adds to yaw (wrapped) and pitch (clamped).
func turn(yaw_delta: float, pitch_delta: float) -> void:
	camera_yaw = wrapf(camera_yaw + yaw_delta, -PI, PI)
	camera_pitch = clampf(camera_pitch + pitch_delta, MIN_PITCH, MAX_PITCH)


## Strongest press over the players in `ids` (an online client merges both keyboard halves and its pad).
func _axis(ids: Array, negative: String, positive: String) -> float:
	var s := 0.0
	for id in ids:
		s += Input.get_action_strength(id + "_" + negative) - Input.get_action_strength(id + "_" + positive)
	return clampf(s, -1.0, 1.0)


static func capture_mouse(on: bool) -> void:
	mouse_captured = on
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if on else Input.MOUSE_MODE_VISIBLE


## Whether the mouse turns this camera: always for an online client's own player, never for a remote
## one, and on the couch only for Wren on the keyboard.
func uses_mouse() -> bool:
	if target == null or not is_instance_valid(target):
		return false
	match controls:
		"all":
			return true
		"own":
			return target.player_id == "p1" and InputSetup.pad_of["p1"] < 0
	return false


func _on_window_input(event: InputEvent) -> void:
	if not uses_mouse():
		return
	if event is InputEventMouseButton and event.pressed:
		capture_mouse(true)
	elif event is InputEventMouseMotion and (mouse_captured or not require_capture):
		turn(-event.relative.x * MOUSE_SENSITIVITY, event.relative.y * MOUSE_SENSITIVITY)


func _pivot_target() -> Vector3:
	return target.global_position + Vector3.UP * PIVOT_HEIGHT


func _arm() -> Basis:
	return Basis.from_euler(Vector3(-camera_pitch, camera_yaw, 0.0))


## How far the arm reaches from the pivot before a sphere of ARM_RADIUS touches the world (layer 1).
func _arm_reach() -> float:
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = _arm_shape
	query.transform = Transform3D(Basis(), _pivot)
	query.motion = _arm() * Vector3(0, 0, DISTANCE)
	query.collision_mask = 1
	var hit := get_world_3d().direct_space_state.cast_motion(query)
	if hit[0] >= 1.0:
		return DISTANCE
	return clampf(DISTANCE * hit[0] - ARM_MARGIN, MIN_ARM, DISTANCE)


func _place() -> void:
	global_position = _pivot + _arm() * Vector3(0, 0, arm_length)
	global_rotation = Vector3(-(camera_pitch - VIEW_TILT), camera_yaw, 0.0)
	if "camera_yaw" in target:
		target.camera_yaw = camera_yaw
	_fade_target()


## Sees everything but the other player's own-view layer, and fades the character when the arm is short.
func _fade_target() -> void:
	var id: String = target.get("player_id") if "player_id" in target else ""
	if not VIEW_LAYER.has(id):
		return
	var other: String = "p2" if id == "p1" else "p1"
	cull_mask = (1 << 20) - 1 & ~VIEW_LAYER[other]
	var animator = target.get("animator")
	if animator != null and animator.has_method("set_view_fade"):
		animator.set_view_fade(arm_length < FADE_ARM, VIEW_LAYER[id], VIEW_LAYER[other])
