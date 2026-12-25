extends Node
## Assigns input devices to the four seats, watches hot-plugging and drives rumble.

signal slot_joined(slot: PlayerSlot)
signal slot_left(slot: PlayerSlot)
signal slot_disconnected(slot: PlayerSlot)
signal slot_reconnected(slot: PlayerSlot)

const MAX_SLOTS := 4
const KEYBOARD := -1
const BOT := -2
const PS_NAMES: Array[String] = ["ps3", "ps4", "ps5", "playstation", "dualsense", "dualshock", "sony"]

var slots: Array[PlayerSlot] = []
## device id -> joypad name, for tests; real names come from Input.
var name_override: Dictionary = {}
var _guids: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Input.joy_connection_changed.connect(on_joy_connection_changed)


## Seats a device in the lowest free slot. Returns null when full or already seated.
func join(device: int) -> PlayerSlot:
	if slot_for(device) != null or slots.size() >= MAX_SLOTS:
		return null
	var index := 0
	while _slot_at(index) != null:
		index += 1
	var slot := PlayerSlot.new(index, device)
	slots.append(slot)
	slots.sort_custom(func(a: PlayerSlot, b: PlayerSlot) -> bool: return a.index < b.index)
	_remember(slot)
	slot_joined.emit(slot)
	return slot


func leave(device: int) -> void:
	var slot := slot_for(device)
	if slot != null:
		remove(slot)


func remove(slot: PlayerSlot) -> void:
	slots.erase(slot)
	_guids.erase(slot.index)
	slot_left.emit(slot)


func clear() -> void:
	for slot: PlayerSlot in slots.duplicate():
		remove(slot)


## The connected slot using this device, or null.
func slot_for(device: int) -> PlayerSlot:
	for slot: PlayerSlot in slots:
		if slot.device == device and slot.connected:
			return slot
	return null


func _slot_at(index: int) -> PlayerSlot:
	for slot: PlayerSlot in slots:
		if slot.index == index:
			return slot
	return null


func disconnected_slots() -> Array[PlayerSlot]:
	var lost: Array[PlayerSlot] = []
	for slot: PlayerSlot in slots:
		if not slot.connected:
			lost.append(slot)
	return lost


func can_takeover(device: int) -> bool:
	return device != BOT and slot_for(device) == null and not disconnected_slots().is_empty()


## Gives the first lost seat to an unassigned device.
func takeover(device: int) -> PlayerSlot:
	if not can_takeover(device):
		return null
	var slot: PlayerSlot = disconnected_slots()[0]
	slot.device = device
	slot.connected = true
	_remember(slot)
	slot_reconnected.emit(slot)
	return slot


func on_joy_connection_changed(device: int, connected: bool) -> void:
	for slot: PlayerSlot in slots:
		if slot.device != device:
			continue
		if not connected and slot.connected:
			slot.connected = false
			slot_disconnected.emit(slot)
		elif connected and not slot.connected and slot_for(device) == null \
				and _guids.get(slot.index, "") == _guid(device):
			# the very same controller came back
			slot.connected = true
			slot_reconnected.emit(slot)


func _input(event: InputEvent) -> void:
	if disconnected_slots().is_empty():
		return
	var device := UiInput.device_of(event)
	if UiInput.is_join_press(event) and can_takeover(device):
		takeover(device)
		get_viewport().set_input_as_handled()


func _remember(slot: PlayerSlot) -> void:
	_guids[slot.index] = _guid(slot.device)


func _guid(device: int) -> String:
	if name_override.has(device):
		return name_override[device]
	if device < 0 or not Input.get_connected_joypads().has(device):
		return ""
	return Input.get_joy_guid(device)


func glyph_set(device: int) -> String:
	if device == KEYBOARD:
		return "kb"
	if device < 0:
		return "xbox"
	var joy_name := str(name_override[device] if name_override.has(device) else Input.get_joy_name(device)).to_lower()
	for part: String in PS_NAMES:
		if joy_name.contains(part):
			return "ps"
	return "xbox"


func rumble(device: int, weak: float, strong: float, seconds: float) -> void:
	if device >= 0 and bool(SaveManager.setting("vibration", true)):
		Input.start_joy_vibration(device, clampf(weak, 0.0, 1.0), clampf(strong, 0.0, 1.0), seconds)
