extends Node
## Assigns input devices to the four seats, watches hot-plugging and drives rumble.

signal slot_joined(slot: PlayerSlot)
signal slot_left(slot: PlayerSlot)
signal slot_disconnected(slot: PlayerSlot)
signal slot_reconnected(slot: PlayerSlot)
## The cook of a seat, or its second cook, changed.
signal slot_changed(slot: PlayerSlot)

const MAX_SLOTS := 4
const KEYBOARD := -1
const BOT := -2
const LOOKS_KEY := "looks"
const DUO_KEY := "duo"
const PS_NAMES: Array[String] = ["ps3", "ps4", "ps5", "playstation", "dualsense", "dualshock", "sony"]

var slots: Array[PlayerSlot] = []
## device id -> joypad name, for tests; real names come from Input.
var name_override: Dictionary = {}
## Whether a person playing alone wants two cooks. Change it with set_duo().
var duo_wanted: bool:
	get:
		return _duo if _duo != null else bool(SaveManager.setting(DUO_KEY, false))
var _guids: Dictionary = {}
## Choices made and not yet saved: seat index -> look, and two cooks or not (null = as saved).
var _looks: Dictionary = {}
var _duo: Variant = null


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
	slot.look = _free_look(preferred_look(index), 1, slot)
	slots.append(slot)
	slots.sort_custom(func(a: PlayerSlot, b: PlayerSlot) -> bool: return a.index < b.index)
	_remember(slot)
	_refresh_partners(slot)
	slot_joined.emit(slot)
	return slot


func leave(device: int) -> void:
	var slot := slot_for(device)
	if slot != null:
		remove(slot)


func remove(slot: PlayerSlot) -> void:
	slots.erase(slot)
	_guids.erase(slot.index)
	_refresh_partners()
	slot_left.emit(slot)


## Empties every seat and forgets the choices that were not saved.
func clear() -> void:
	for slot: PlayerSlot in slots.duplicate():
		remove(slot)
	_looks.clear()
	_duo = null


## The next cook nobody else at the table has, going `dir` (-1 or 1) from the seat's own.
func cycle_look(slot: PlayerSlot, dir: int) -> void:
	if dir == 0 or not slots.has(slot):
		return
	var step := signi(dir)
	var next := _free_look(slot.look + step, step, slot)
	if next == slot.look:
		return
	slot.look = next
	_looks[slot.index] = next
	_refresh_partners(slot)
	slot_changed.emit(slot)


func set_duo(on: bool) -> void:
	_duo = on
	_refresh_partners()


## The look this seat picked last, or the one that goes with the seat.
func preferred_look(index: int) -> int:
	if _looks.has(index):
		return _looks[index]
	var saved: Variant = SaveManager.setting(LOOKS_KEY, [])
	if saved is Array and index < (saved as Array).size():
		var value: Variant = (saved as Array)[index]
		# the file may be damaged: only a whole number in range counts
		if (value is float or value is int) and float(value) >= 0.0 and float(value) < PlayerSlot.LOOKS \
				and float(value) == floorf(float(value)):
			return int(value)
	return index


## Writes the choices of this visit to the save file. Writing re-applies every setting, so the lobby
## calls this when it is left, not on every press.
func save_choices() -> void:
	if not _looks.is_empty():
		var looks: Array = []
		for i in MAX_SLOTS:
			looks.append(preferred_look(i))
		SaveManager.set_setting(LOOKS_KEY, looks)
		_looks.clear()
	if _duo != null:
		if bool(_duo) != bool(SaveManager.setting(DUO_KEY, false)):
			SaveManager.set_setting(DUO_KEY, _duo)
		_duo = null


## `want`, or the first look after it in the direction of `step` that no other seat has.
func _free_look(want: int, step: int, asking: PlayerSlot) -> int:
	for i in PlayerSlot.LOOKS:
		var look := posmod(want + i * step, PlayerSlot.LOOKS)
		if not slots.any(func(other: PlayerSlot) -> bool: return other != asking and other.look == look):
			return look
	return asking.look


## A second cook only for a person alone who wants one: the look of seat 2, or the next one along
## when that is the person's own. `quiet` is a slot whose change the caller announces itself.
func _refresh_partners(quiet: PlayerSlot = null) -> void:
	for slot: PlayerSlot in slots:
		var partner := -1
		if slots.size() == 1 and duo_wanted:
			partner = preferred_look(1)
			if partner == slot.look:
				partner = posmod(partner + 1, PlayerSlot.LOOKS)
		if partner != slot.partner:
			slot.partner = partner
			if slot != quiet:
				slot_changed.emit(slot)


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
