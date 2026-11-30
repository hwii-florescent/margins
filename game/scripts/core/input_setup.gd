extends Node
## Two-player input. Gamepads first: each pad joins by pressing A (first pad = Wren/p1,
## second = Ollie/p2). A pad that disconnects leaves its player "waiting" until any pad presses A.
## Keyboard fallback is always active: P1 WASD move, Space jump, E tool, Q dash, F grab, R ping;
## P2 arrows move, Right Shift jump, / tool, . dash, ; grab, ' ping. Enter or Start = `start`.
## Camera: P1 mouse (FollowCamera) or Z/C turn, T/G tilt; P2 [ / ] turn, P/L tilt.
## Pad: A jump, B dash, X grab, RT tool, RB ping, right stick camera.

signal pads_changed

const PLAYERS := ["p1", "p2"]
const ACTIONS := ["left", "right", "forward", "back", "jump", "tool", "dash", "grab", "ping", "look_left", "look_right", "look_up", "look_down"]
const DEADZONE := 0.2
const FREE := -1
const KEYBOARD := -2

const KEYS := {
	"p1": {"left": KEY_A, "right": KEY_D, "forward": KEY_W, "back": KEY_S, "jump": KEY_SPACE, "tool": KEY_E,
		"dash": KEY_Q, "grab": KEY_F, "ping": KEY_R,
		"look_left": KEY_Z, "look_right": KEY_C, "look_up": KEY_T, "look_down": KEY_G},
	"p2": {"left": KEY_LEFT, "right": KEY_RIGHT, "forward": KEY_UP, "back": KEY_DOWN, "jump": KEY_SHIFT, "tool": KEY_SLASH,
		"dash": KEY_PERIOD, "grab": KEY_SEMICOLON, "ping": KEY_APOSTROPHE,
		"look_left": KEY_BRACKETLEFT, "look_right": KEY_BRACKETRIGHT, "look_up": KEY_P, "look_down": KEY_L},
}

var pad_of := {"p1": FREE, "p2": FREE}  ## joypad device id, FREE, or KEYBOARD
var _waiting := {"p1": false, "p2": false}


func _ready() -> void:
	_register_actions()
	Input.joy_connection_changed.connect(_on_joy_connection_changed)


func _register_actions() -> void:
	for player in PLAYERS:
		for action in ACTIONS:
			var name := "%s_%s" % [player, action]
			if InputMap.has_action(name):
				continue
			InputMap.add_action(name, DEADZONE)
			var key := InputEventKey.new()
			key.physical_keycode = KEYS[player][action]
			if player == "p2" and action == "jump":
				key.location = KEY_LOCATION_RIGHT
			InputMap.action_add_event(name, key)
	if not InputMap.has_action("start"):
		InputMap.add_action("start")
		for keycode in [KEY_ENTER, KEY_KP_ENTER]:
			var key := InputEventKey.new()
			key.physical_keycode = keycode
			InputMap.action_add_event("start", key)
		var pad_start := InputEventJoypadButton.new()
		pad_start.device = -1  # any pad
		pad_start.button_index = JOY_BUTTON_START
		InputMap.action_add_event("start", pad_start)


## Gives `device` to a player: first to one waiting to rejoin, then to the first free slot.
## Returns "p1"/"p2", or "" if the pad is already playing or no slot is open.
func claim(device: int) -> String:
	for player in PLAYERS:
		if pad_of[player] == device and not _waiting[player]:
			return ""
	for player in PLAYERS:
		if _waiting[player]:
			return _take(player, device)
	for player in PLAYERS:
		if pad_of[player] == FREE:
			return _take(player, device)
	return ""


## A player who joined with the keyboard keeps their slot, so no pad takes it.
func join_keyboard(player: String) -> void:
	if pad_of[player] == FREE:
		pad_of[player] = KEYBOARD
		pads_changed.emit()


func is_waiting(player: String) -> bool:
	return _waiting[player]


func has_waiting() -> bool:
	return _waiting.values().has(true)


func reset_pads() -> void:
	for player in PLAYERS:
		_bind_pad(player, FREE)
		_waiting[player] = false
	pads_changed.emit()


## A pad that disconnects leaves its player waiting; if the same device comes back, play resumes.
func _on_joy_connection_changed(device: int, connected: bool) -> void:
	for player in PLAYERS:
		if pad_of[player] == device:
			_waiting[player] = not connected
	pads_changed.emit()


func _take(player: String, device: int) -> String:
	_bind_pad(player, device)
	_waiting[player] = false
	pads_changed.emit()
	return player


func _bind_pad(player: String, device: int) -> void:
	pad_of[player] = device
	for action in ACTIONS:
		var name := "%s_%s" % [player, action]
		for e in InputMap.action_get_events(name):
			if e is InputEventJoypadButton or e is InputEventJoypadMotion:
				InputMap.action_erase_event(name, e)
	if device < 0:  # FREE or KEYBOARD: no pad bindings
		return
	_add_axis(player + "_left", device, JOY_AXIS_LEFT_X, -1.0)
	_add_axis(player + "_right", device, JOY_AXIS_LEFT_X, 1.0)
	_add_axis(player + "_forward", device, JOY_AXIS_LEFT_Y, -1.0)
	_add_axis(player + "_back", device, JOY_AXIS_LEFT_Y, 1.0)
	_add_button(player + "_left", device, JOY_BUTTON_DPAD_LEFT)
	_add_button(player + "_right", device, JOY_BUTTON_DPAD_RIGHT)
	_add_button(player + "_forward", device, JOY_BUTTON_DPAD_UP)
	_add_button(player + "_back", device, JOY_BUTTON_DPAD_DOWN)
	_add_button(player + "_jump", device, JOY_BUTTON_A)
	_add_axis(player + "_tool", device, JOY_AXIS_TRIGGER_RIGHT, 1.0)
	_add_button(player + "_dash", device, JOY_BUTTON_B)
	_add_button(player + "_grab", device, JOY_BUTTON_X)
	_add_button(player + "_ping", device, JOY_BUTTON_RIGHT_SHOULDER)
	_add_axis(player + "_look_left", device, JOY_AXIS_RIGHT_X, -1.0)
	_add_axis(player + "_look_right", device, JOY_AXIS_RIGHT_X, 1.0)
	_add_axis(player + "_look_up", device, JOY_AXIS_RIGHT_Y, -1.0)
	_add_axis(player + "_look_down", device, JOY_AXIS_RIGHT_Y, 1.0)


func _add_axis(action: String, device: int, axis: JoyAxis, direction: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.device = device
	e.axis = axis
	e.axis_value = direction
	InputMap.action_add_event(action, e)


func _add_button(action: String, device: int, button: JoyButton) -> void:
	var e := InputEventJoypadButton.new()
	e.device = device
	e.button_index = button
	InputMap.action_add_event(action, e)
