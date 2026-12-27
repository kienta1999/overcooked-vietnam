class_name UiLobby extends UiScreen
## Press to join: up to four seats. Start goes on to the level select.

## Mashing the button to join must not start the game before the others are in.
const JOIN_GRACE_MS := 1000

var cards: Array[UiPlayerCard] = []
var start_button: Button
var _joined_at := 0
## Where each pad's left stick is, and what the event being handled was.
var _sticks: Dictionary = {}
var _from_stick := false
var _echo := false


func build() -> void:
	add_child(UiBackdrop.new(0.3))
	stage.add_child(UiCanvas.new(_paint_head, Rect2(0, 0, 1920, 200)))
	for i in 4:
		var card := UiPlayerCard.new(i)
		card.position = Vector2(100 + i * 440, 195)
		cards.append(card)
		stage.add_child(card)
	start_button = button("LOBBY_START", Rect2(1280, 892, 500, 86), _start)
	button("MENU_BACK", Rect2(140, 892, 300, 86), _to_menu)
	var bar := UiHintBar.new([["accept", "HINT_JOIN"], ["sides", "HINT_LOOK"], ["back", "HINT_LEAVE"],
		["start", "HINT_START"]])
	bar.position = Vector2(0, 1000)
	stage.add_child(bar)
	for s: Signal in [PlayerManager.slot_joined, PlayerManager.slot_left, PlayerManager.slot_reconnected]:
		s.connect(_on_slots_changed)
	PlayerManager.slot_disconnected.connect(_on_disconnected)
	PlayerManager.slot_changed.connect(_on_slot_changed)
	_drop_lost()
	_refresh.call_deferred()


func first_item() -> Control:
	return items[1] if PlayerManager.slots.is_empty() else start_button


func _paint_head(c: UiCanvas) -> void:
	UiStyle.plate(c, Rect2(560, 36, 800, 120), UiStyle.JADE, UiStyle.CREAM, 60)
	UiStyle.text(c, Vector2(960, 96), tr("LOBBY_TITLE"), 66, UiStyle.CREAM, UiStyle.title_font(),
		HORIZONTAL_ALIGNMENT_CENTER, 0, UiStyle.INK, 700)


func _drop_lost() -> void:
	for slot: PlayerSlot in PlayerManager.disconnected_slots():
		PlayerManager.remove(slot)


func _on_disconnected(slot: PlayerSlot) -> void:
	PlayerManager.remove(slot)


func _on_slots_changed(_slot: PlayerSlot) -> void:
	_refresh()


func _refresh() -> void:
	for card: UiPlayerCard in cards:
		var found: PlayerSlot = null
		for slot: PlayerSlot in PlayerManager.slots:
			if slot.index == card.index:
				found = slot
		card.set_slot(found)
	start_button.disabled = PlayerManager.slots.is_empty()
	focus_item(items[1] if start_button.disabled else start_button, true)


## A look or a second cook changed: the cards only, the focus stays.
func _on_slot_changed(slot: PlayerSlot) -> void:
	for card: UiPlayerCard in cards:
		if card.slot == slot:
			card.refresh()


func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	_echo = key != null and key.echo
	var motion := event as InputEventJoypadMotion
	_from_stick = motion != null
	if motion != null and motion.axis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y]:
		var at: Vector2 = _sticks.get(motion.device, Vector2.ZERO)
		if motion.axis == JOY_AXIS_LEFT_X:
			at.x = motion.axis_value
		else:
			at.y = motion.axis_value
		_sticks[motion.device] = at
	super._input(event)


## A seated player's directions choose: left / right the cook, up / down one cook or two.
func _choose(act: StringName, slot: PlayerSlot, device: int) -> void:
	# a held key or a slanted stick must not race through the cooks or flip the number of them
	if _echo:
		return
	var sideways := act == &"left" or act == &"right"
	if _from_stick:
		var at: Vector2 = _sticks.get(device, Vector2.ZERO)
		if sideways != (absf(at.x) >= absf(at.y)):
			return
	if sideways:
		PlayerManager.cycle_look(slot, -1 if act == &"left" else 1)
	elif PlayerManager.slots.size() == 1:
		PlayerManager.set_duo(not PlayerManager.duo_wanted)
	else:
		return
	AudioManager.play(&"ui_move")


func handle(act: StringName, device: int) -> void:
	var slot := PlayerManager.slot_for(device)
	if slot != null and act in [&"left", &"right", &"up", &"down"]:
		_choose(act, slot, device)
		return
	match act:
		&"accept":
			if slot == null:
				_join(device)
			elif Time.get_ticks_msec() - _joined_at > JOIN_GRACE_MS:
				_start()  # the Start button has the focus, so the select button must work on it
		&"start":
			if PlayerManager.slots.is_empty():
				_join(device)
			else:
				_start()
		&"back":
			AudioManager.play(&"ui_back")
			if slot != null:
				PlayerManager.leave(device)
			else:
				_to_menu()


func _join(device: int) -> void:
	if PlayerManager.join(device) != null:
		_joined_at = Time.get_ticks_msec()
		AudioManager.play(&"ui_ok")
		PlayerManager.rumble(device, 0.3, 0.6, 0.2)


func _to_menu() -> void:
	PlayerManager.save_choices()
	Game.goto_menu()


func _start() -> void:
	if not PlayerManager.slots.is_empty():
		PlayerManager.save_choices()
		Game.goto_level_select()
