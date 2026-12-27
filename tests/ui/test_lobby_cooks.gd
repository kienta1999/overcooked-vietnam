extends "res://tests/ui/ui_test.gd"
## Choosing a cook in the lobby, and one person with two cooks.


func _lobby() -> UiLobby:
	Game.goto_lobby()
	await wait_screen(&"lobby")
	return Game.screen as UiLobby


func _looks() -> Array:
	return PlayerManager.slots.map(func(s: PlayerSlot) -> int: return s.look)


func test_first_visit_gives_seat_n_look_n() -> void:
	for device in 4:
		PlayerManager.join(device)
	assert_eq(_looks(), [0, 1, 2, 3])


func test_cycling_skips_taken_looks_and_wraps() -> void:
	var one := PlayerManager.join(0)
	PlayerManager.join(1)
	watch_signals(PlayerManager)
	PlayerManager.cycle_look(one, 1)
	assert_eq(one.look, 2, "1 is taken")
	PlayerManager.cycle_look(one, -1)
	assert_eq(one.look, 0)
	PlayerManager.cycle_look(one, -1)
	assert_eq(one.look, PlayerSlot.LOOKS - 1)
	PlayerManager.cycle_look(one, 1)
	assert_eq(one.look, 0)
	assert_signal_emit_count(PlayerManager, "slot_changed", 4)


func test_looks_are_saved_when_the_lobby_is_left_and_restored() -> void:
	var lobby := await _lobby()
	await pad(JOY_BUTTON_A)
	await pad(JOY_BUTTON_A, 1)
	await pad(JOY_BUTTON_DPAD_LEFT, 1)
	await pad(JOY_BUTTON_DPAD_RIGHT)
	await pad(JOY_BUTTON_DPAD_RIGHT)
	assert_eq(_looks(), [2, PlayerSlot.LOOKS - 1], "1 is free again once seat 2 has moved")
	assert_eq(SaveManager.setting("looks", []), [], "not written on every press")
	assert_eq(lobby.cards[0].slot.look, 2)
	lobby._start()
	await wait_screen(&"level_select")
	PlayerManager.clear()
	SaveManager.load_data()
	assert_eq(PlayerManager.join(0).look, 2)
	assert_eq(PlayerManager.join(1).look, PlayerSlot.LOOKS - 1)


func test_leaving_the_lobby_to_the_menu_saves_too() -> void:
	await _lobby()
	await pad(JOY_BUTTON_A)
	await pad(JOY_BUTTON_DPAD_LEFT)
	await pad(JOY_BUTTON_B)
	await pad(JOY_BUTTON_B)
	await wait_screen(&"menu")
	assert_eq(int((SaveManager.setting("looks", []) as Array)[0]), PlayerSlot.LOOKS - 1)


func test_a_saved_look_that_is_taken_gives_the_next_free_one() -> void:
	SaveManager.set_setting("looks", [5, 5, 6, 6])
	for device in 4:
		PlayerManager.join(device)
	assert_eq(_looks(), [5, 6, 7, 0])


func test_damaged_choices_fall_back_quietly() -> void:
	for bad: Variant in ["nonsense", 7, {"a": 1}, [], [-1, 99, 2.5, "x"], [null, INF, true]]:
		SaveManager.set_setting("looks", bad)
		SaveManager.set_setting("duo", bad)
		PlayerManager.clear()
		var slot := PlayerManager.join(0)
		assert_eq(slot.look, 0, str(bad))
		assert_false(PlayerManager.duo_wanted, str(bad))
		assert_eq(slot.partner, -1, str(bad))
		assert_eq(PlayerManager.join(1).look, 1, str(bad))


func test_up_or_down_switches_the_number_of_cooks_only_when_alone() -> void:
	var lobby := await _lobby()
	await pad(JOY_BUTTON_A)
	var slot := PlayerManager.slots[0]
	assert_eq(slot.partner, -1, "off at first")
	await pad(JOY_BUTTON_DPAD_DOWN)
	assert_true(PlayerManager.duo_wanted)
	assert_eq(slot.partner, 1)
	assert_not_null(lobby.cards[0]._partner)
	await pad(JOY_BUTTON_A, 1)
	assert_eq(slot.partner, -1, "two people: one cook each")
	assert_null(lobby.cards[0]._partner)
	await pad(JOY_BUTTON_DPAD_UP)
	assert_true(PlayerManager.duo_wanted, "no toggle with company")
	assert_eq(slot.partner, -1)
	await pad(JOY_BUTTON_B, 1)
	assert_eq(slot.partner, 1, "the choice is back")
	await pad(JOY_BUTTON_DPAD_UP)
	assert_eq(slot.partner, -1)


func test_the_partner_is_never_the_own_look() -> void:
	var slot := PlayerManager.join(0)
	PlayerManager.set_duo(true)
	for i in PlayerSlot.LOOKS * 2:
		PlayerManager.cycle_look(slot, 1)
		assert_ne(slot.partner, slot.look)
		assert_between(slot.partner, 0, PlayerSlot.LOOKS - 1)


func test_two_cooks_are_saved() -> void:
	await _lobby()
	await key(KEY_J)
	await key(KEY_S)
	assert_true(PlayerManager.duo_wanted)
	(Game.screen as UiLobby)._start()
	await wait_screen(&"level_select")
	PlayerManager.clear()
	assert_true(PlayerManager.duo_wanted)
	assert_eq(PlayerManager.join(0).partner, 1)


func test_a_held_key_or_stick_does_not_race_through_the_cooks() -> void:
	await _lobby()
	await key(KEY_J)
	var slot := PlayerManager.slots[0]
	await key(KEY_D)
	assert_eq(slot.look, 1)
	var held := InputEventKey.new()
	held.keycode = KEY_D
	held.pressed = true
	held.echo = true
	for i in 5:
		await send(held)
	assert_eq(slot.look, 1, "key repeat is ignored")
	await pad(JOY_BUTTON_A, 0)
	var other := PlayerManager.slot_for(0)
	var before := other.look
	var e := InputEventJoypadMotion.new()
	e.device = 0
	e.axis = JOY_AXIS_LEFT_X
	for value: float in [0.7, 0.9, 0.5, 0.95, 1.0]:
		e.axis_value = value
		await send(e.duplicate())
	assert_eq(other.look, before + 1, "one push, one cook")
	# a slant that is mostly sideways must not flip the number of cooks either
	var slant := e.duplicate() as InputEventJoypadMotion
	slant.axis = JOY_AXIS_LEFT_Y
	slant.axis_value = 0.7
	await send(slant)
	assert_false(PlayerManager.duo_wanted)
	for axis: JoyAxis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y]:
		e.axis = axis
		e.axis_value = 0.0
		await send(e.duplicate())


func test_card_shows_the_chosen_cook_and_frees_the_old_one() -> void:
	var lobby := await _lobby()
	await pad(JOY_BUTTON_A)
	var card := lobby.cards[0]
	var old := card._character
	await pad(JOY_BUTTON_DPAD_RIGHT)
	assert_ne(card._character, old)
	await frames(3)
	assert_false(is_instance_valid(old))
	assert_eq(card._port.find_children("*", "", false, false).filter(
		func(n: Node) -> bool: return n is CharacterVisual).size(), 1)


## A card that showed two cooks and then gets a fresh slot must not keep the second one.
func test_a_card_drops_the_second_cook_when_its_seat_changes_hands() -> void:
	var lobby := await _lobby()
	PlayerManager.set_duo(true)
	await pad(JOY_BUTTON_A)
	var card := lobby.cards[0]
	assert_not_null(card._partner)
	var two := PlayerSlot.new(0, 3)
	card.set_slot(two)
	assert_null(card._partner)
	await frames(3)
	assert_eq(card._port.find_children("*", "", false, false).filter(
		func(n: Node) -> bool: return n is CharacterVisual).size(), 1)
