extends Node
## Two-player input. Gamepads first: each pad joins by pressing A (first pad = Wren/p1,
## second = Ollie/p2). A pad that disconnects leaves its player "waiting" until any pad presses A.
## Keyboard fallback is always active: P1 WASD/Space/E, P2 arrows/Right Shift//. Enter or Start = `start`.

signal pads_changed

const PLAYERS := ["p1", "p2"]
const ACTIONS := ["left", "right", "forward", "back", "jump", "tool"]
const DEADZONE := 0.2

const KEYS := {
	"p1": {"left": KEY_A, "right": KEY_D, "forward": KEY_W, "back": KEY_S, "jump": KEY_SPACE, "tool": KEY_E},
	"p2": {"left": KEY_LEFT, "right": KEY_RIGHT, "forward": KEY_UP, "back": KEY_DOWN, "jump": KEY_SHIFT, "tool": KEY_SLASH},
}

var pad_of := {"p1": -1, "p2": -1}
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


## Gives `device` to the first free (or waiting) player. Returns "p1"/"p2", or "" if none.
func claim(device: int) -> String:
	if pad_of.values().has(device):
		return ""
	for player in PLAYERS:
		if pad_of[player] == -1 or _waiting[player]:
			_bind_pad(player, device)
			_waiting[player] = false
			pads_changed.emit()
			return player
	return ""


func is_waiting(player: String) -> bool:
	return _waiting[player]


func is_joined(player: String) -> bool:
	return pad_of[player] != -1 and not _waiting[player]


func reset_pads() -> void:
	for player in PLAYERS:
		_bind_pad(player, -1)
		_waiting[player] = false
	pads_changed.emit()


func _on_joy_connection_changed(device: int, connected: bool) -> void:
	if connected:
		return
	for player in PLAYERS:
		if pad_of[player] == device:
			_waiting[player] = true
	pads_changed.emit()


func _bind_pad(player: String, device: int) -> void:
	pad_of[player] = device
	for action in ACTIONS:
		var name := "%s_%s" % [player, action]
		for e in InputMap.action_get_events(name):
			if e is InputEventJoypadButton or e is InputEventJoypadMotion:
				InputMap.action_erase_event(name, e)
	if device < 0:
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
	_add_button(player + "_tool", device, JOY_BUTTON_RIGHT_SHOULDER)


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
