extends "res://tests/ui/ui_test.gd"


func test_join_takes_lowest_free_slot() -> void:
	watch_signals(PlayerManager)
	assert_eq(PlayerManager.join(0).index, 0)
	assert_eq(PlayerManager.join(PlayerManager.KEYBOARD).index, 1)
	assert_eq(PlayerManager.join(1).index, 2)
	PlayerManager.leave(PlayerManager.KEYBOARD)
	assert_eq(PlayerManager.join(5).index, 1)
	assert_signal_emit_count(PlayerManager, "slot_joined", 4)
	assert_signal_emit_count(PlayerManager, "slot_left", 1)


func test_no_double_join_and_four_at_most() -> void:
	for device in 4:
		assert_not_null(PlayerManager.join(device))
	assert_null(PlayerManager.join(0))
	assert_null(PlayerManager.join(7))
	assert_eq(PlayerManager.slots.size(), 4)


func test_disconnect_and_takeover() -> void:
	PlayerManager.join(0)
	PlayerManager.join(1)
	watch_signals(PlayerManager)
	PlayerManager.on_joy_connection_changed(1, false)
	assert_signal_emitted(PlayerManager, "slot_disconnected")
	assert_false(PlayerManager.slots[1].connected)
	assert_false(PlayerManager.can_takeover(0), "a seated pad cannot take another seat")
	await pad(JOY_BUTTON_A, 3)
	assert_signal_emitted(PlayerManager, "slot_reconnected")
	assert_true(PlayerManager.slots[1].connected)
	assert_eq(PlayerManager.slots[1].device, 3)
	assert_eq(PlayerManager.slots[1].index, 1)


func test_same_pad_returns_to_its_seat() -> void:
	PlayerManager.name_override[2] = "PS5 Controller"
	PlayerManager.join(2)
	PlayerManager.on_joy_connection_changed(2, false)
	PlayerManager.on_joy_connection_changed(2, true)
	assert_true(PlayerManager.slots[0].connected)


func test_glyph_sets() -> void:
	PlayerManager.name_override = {0: "PS5 Controller", 1: "DualSense Wireless Controller", 2: "Xbox Series Controller",
		3: "Steam Virtual Gamepad", 4: "Some Unknown Pad"}
	assert_eq(PlayerManager.glyph_set(0), "ps")
	assert_eq(PlayerManager.glyph_set(1), "ps")
	assert_eq(PlayerManager.glyph_set(2), "xbox")
	assert_eq(PlayerManager.glyph_set(3), "xbox")
	assert_eq(PlayerManager.glyph_set(4), "xbox")
	assert_eq(PlayerManager.glyph_set(PlayerManager.KEYBOARD), "kb")


func test_rumble_setting_is_safe() -> void:
	SaveManager.set_setting("vibration", false)
	PlayerManager.rumble(0, 1.0, 1.0, 0.1)
	PlayerManager.rumble(PlayerManager.KEYBOARD, 1.0, 1.0, 0.1)
	pass_test("no error")
