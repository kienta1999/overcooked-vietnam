class_name PlayerInput extends Node
## Input of one seat: a joypad (device >= 0) or the keyboard (device -1).
## Presses are queued in _input and consumed by the physics step, so none are lost.

const KB_GRAB: Array[Key] = [KEY_J, KEY_SPACE]
const KB_INTERACT: Array[Key] = [KEY_K, KEY_E]
const KB_DASH: Array[Key] = [KEY_L, KEY_SHIFT]
const KB_SWITCH: Array[Key] = [KEY_Q, KEY_TAB]
const PAD_SWITCH: Array[JoyButton] = [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER]

var device: int = -1
## When set, the seat decides the device: a lost pad can be replaced mid level.
var slot: PlayerSlot = null
var move: Vector2 = Vector2.ZERO
var interact_held: bool = false
## The resting cook of a duo: the pad is with the other one.
var parked: bool = false
## A resting cook holds the work button by itself until that work is done.
var keep_working: bool = false
var _switches: int = 0
var _grabs: int = 0
var _dashes: int = 0


func _init(p_device: int = -1, p_slot: PlayerSlot = null) -> void:
	device = p_device
	slot = p_slot


func _notification(what: int) -> void:
	# A button that closed the pause menu must not also act in the kitchen.
	if what == NOTIFICATION_UNPAUSED:
		clear()


func _input(event: InputEvent) -> void:
	_follow_seat()
	# Both cooks of a duo hear every event: only the one being played may act on it.
	if parked:
		return
	if device == -1 and event is InputEventKey:
		var key: InputEventKey = event
		if not key.pressed or key.echo:
			return
		if KB_GRAB.has(key.physical_keycode):
			_grabs += 1
		elif KB_DASH.has(key.physical_keycode):
			_dashes += 1
		elif KB_SWITCH.has(key.physical_keycode) and not _other_switch_key(key.physical_keycode):
			_switches += 1
	elif device >= 0 and event is InputEventJoypadButton and event.device == device:
		var button: InputEventJoypadButton = event
		if not button.pressed:
			return
		if button.button_index == JOY_BUTTON_A:
			_grabs += 1
		elif button.button_index == JOY_BUTTON_B:
			_dashes += 1
		elif PAD_SWITCH.has(button.button_index) and not _other_shoulder(button.button_index):
			_switches += 1


## Called once per physics tick before the player moves.
func update(_delta: float) -> void:
	_follow_seat()
	if slot != null and not slot.connected:
		move = Vector2.ZERO
		interact_held = false
		clear()
		return
	if parked:
		_rest()
		return
	if device >= 0:
		var stick := Vector2(Input.get_joy_axis(device, JOY_AXIS_LEFT_X), Input.get_joy_axis(device, JOY_AXIS_LEFT_Y))
		var pad := Vector2(
			_pad(JOY_BUTTON_DPAD_RIGHT) - _pad(JOY_BUTTON_DPAD_LEFT),
			_pad(JOY_BUTTON_DPAD_DOWN) - _pad(JOY_BUTTON_DPAD_UP))
		move = apply_deadzone(stick)
		if pad != Vector2.ZERO:
			move = pad.normalized()
		interact_held = Input.is_joy_button_pressed(device, JOY_BUTTON_X)
	elif device == -1:
		var x: float = _keys(KEY_D, KEY_RIGHT) - _keys(KEY_A, KEY_LEFT)
		var y: float = _keys(KEY_S, KEY_DOWN) - _keys(KEY_W, KEY_UP)
		move = Vector2(x, y).limit_length(1.0)
		interact_held = Input.is_physical_key_pressed(KEY_K) or Input.is_physical_key_pressed(KEY_E)


## Radial deadzone of 0.2, the rest rescaled to 0..1.
static func apply_deadzone(stick: Vector2, zone: float = 0.2) -> Vector2:
	var length: float = stick.length()
	if length <= zone:
		return Vector2.ZERO
	return stick / length * minf((length - zone) / (1.0 - zone), 1.0)


func _follow_seat() -> void:
	if slot != null:
		device = slot.device


func _rest() -> void:
	move = Vector2.ZERO
	interact_held = keep_working
	clear()


## Two switch buttons pressed together are one switch, not two.
func _other_switch_key(pressed: Key) -> bool:
	return KB_SWITCH.any(func(k: Key) -> bool: return k != pressed and Input.is_physical_key_pressed(k))


func _other_shoulder(pressed: JoyButton) -> bool:
	return PAD_SWITCH.any(func(b: JoyButton) -> bool: return b != pressed and Input.is_joy_button_pressed(device, b))


func press_grab() -> void:
	_grabs += 1


func press_dash() -> void:
	_dashes += 1


func press_switch() -> void:
	_switches += 1


## All presses since the last tick count as one.
func consume_switch() -> bool:
	var pressed: bool = _switches > 0 and (slot == null or slot.connected)
	_switches = 0
	return pressed


func consume_grab() -> bool:
	if _grabs <= 0:
		return false
	_grabs -= 1
	return true


func consume_dash() -> bool:
	if _dashes <= 0:
		return false
	_dashes -= 1
	return true


func clear() -> void:
	_grabs = 0
	_dashes = 0
	_switches = 0


func _pad(button: JoyButton) -> float:
	return 1.0 if Input.is_joy_button_pressed(device, button) else 0.0


func _keys(a: Key, b: Key) -> float:
	return 1.0 if Input.is_physical_key_pressed(a) or Input.is_physical_key_pressed(b) else 0.0
