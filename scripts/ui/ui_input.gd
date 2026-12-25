class_name UiInput extends RefCounted
## Turns raw events from any pad or the keyboard into menu actions.
## Actions: up, down, left, right, accept, start, back.

const PRESS_AT := 0.6
const RELEASE_AT := 0.3

static var last_device := -1
static var _axis_state: Dictionary = {}


static func device_of(event: InputEvent) -> int:
	if event is InputEventJoypadButton or event is InputEventJoypadMotion:
		return event.device
	return -1


static func track(event: InputEvent) -> void:
	var motion := event as InputEventJoypadMotion
	if event is InputEventKey or event is InputEventJoypadButton \
			or (motion != null and absf(motion.axis_value) > PRESS_AT):
		last_device = device_of(event)


## Join button: cross / A on a pad, J or Space on the keyboard.
static func is_join_press(event: InputEvent) -> bool:
	var button := event as InputEventJoypadButton
	if button != null:
		return button.pressed and button.button_index == JOY_BUTTON_A
	var key := event as InputEventKey
	return key != null and key.pressed and not key.echo and key.keycode in [KEY_J, KEY_SPACE]


static func action(event: InputEvent) -> StringName:
	var button := event as InputEventJoypadButton
	if button != null:
		if not button.pressed:
			return &""
		match button.button_index:
			JOY_BUTTON_A: return &"accept"
			JOY_BUTTON_B: return &"back"
			JOY_BUTTON_START: return &"start"
			JOY_BUTTON_DPAD_UP: return &"up"
			JOY_BUTTON_DPAD_DOWN: return &"down"
			JOY_BUTTON_DPAD_LEFT: return &"left"
			JOY_BUTTON_DPAD_RIGHT: return &"right"
		return &""
	var key := event as InputEventKey
	if key != null:
		if not key.pressed:
			return &""
		var repeatable: StringName = &""
		match key.keycode:
			KEY_UP, KEY_W: repeatable = &"up"
			KEY_DOWN, KEY_S: repeatable = &"down"
			KEY_LEFT, KEY_A: repeatable = &"left"
			KEY_RIGHT, KEY_D: repeatable = &"right"
		if repeatable != &"" or key.echo:
			return repeatable
		match key.keycode:
			KEY_J, KEY_SPACE: return &"accept"
			KEY_ENTER, KEY_KP_ENTER: return &"start"
			KEY_ESCAPE, KEY_L, KEY_BACKSPACE: return &"back"
		return &""
	var motion := event as InputEventJoypadMotion
	if motion != null and motion.axis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y]:
		var id := "%d:%d" % [motion.device, motion.axis]
		var held := int(_axis_state.get(id, 0))
		if absf(motion.axis_value) < RELEASE_AT:
			_axis_state[id] = 0
		elif absf(motion.axis_value) > PRESS_AT and held != int(signf(motion.axis_value)):
			_axis_state[id] = int(signf(motion.axis_value))
			if motion.axis == JOY_AXIS_LEFT_X:
				return &"right" if motion.axis_value > 0 else &"left"
			return &"down" if motion.axis_value > 0 else &"up"
	return &""
