extends "res://tests/ui/ui_test.gd"


func test_pad_only_flow_from_title_to_results_and_back() -> void:
	PlayerManager.name_override[0] = "PS5 Controller"
	Game.goto_menu()
	await wait_screen(&"menu")
	assert_eq(focused_text(), "MENU_PLAY")
	await pad(JOY_BUTTON_A)
	await wait_screen(&"lobby")
	assert_eq(PlayerManager.slots.size(), 0)
	await pad(JOY_BUTTON_A)
	assert_eq(PlayerManager.slots.size(), 1)
	assert_eq(focused_text(), "LOBBY_START")
	await pad(JOY_BUTTON_A, 1)
	assert_eq(PlayerManager.slots.size(), 2)
	await pad(JOY_BUTTON_B, 1)
	assert_eq(PlayerManager.slots.size(), 1)
	await pad(JOY_BUTTON_START)
	await wait_screen(&"level_select")
	await pad(JOY_BUTTON_A)
	await wait_screen(&"level")
	assert_eq(Game.level_id, "pho_sang")
	assert_false(get_tree().paused)
	assert_not_null(Game.hud)
	Game.session.call("finish", 2)
	await wait_screen(&"results")
	assert_eq(SaveManager.best_stars("pho_sang"), 2)
	var results := Game.screen as UiResults
	await pad(JOY_BUTTON_A)
	assert_false(results.is_done(), "a press meant for the kitchen is ignored")
	results.quiet = 0.0
	await pad(JOY_BUTTON_A)
	assert_true(results.is_done(), "first press skips the count-up")
	assert_eq(Game.screen_name, &"results")
	await pad(JOY_BUTTON_A)
	assert_eq(Game.screen_name, &"results", "mashing does not skip the stars")
	results.quiet = 0.0
	assert_eq(focused_text(), "RESULT_NEXT")
	await pad(JOY_BUTTON_A)
	await wait_screen(&"level")
	assert_eq(Game.level_id, "xe_banh_mi")
	await pad(JOY_BUTTON_START)
	assert_not_null(Game.pause_menu)
	assert_true(get_tree().paused)
	for i in 3:
		await pad(JOY_BUTTON_DPAD_DOWN)
	await pad(JOY_BUTTON_A)
	await wait_screen(&"level_select")
	assert_false(get_tree().paused)
	await pad(JOY_BUTTON_B)
	await wait_screen(&"lobby")
	await pad(JOY_BUTTON_B)
	await pad(JOY_BUTTON_B)
	await wait_screen(&"menu")


func test_keyboard_only_single_player() -> void:
	Game.goto_menu()
	await wait_screen(&"menu")
	await key(KEY_ENTER)
	await wait_screen(&"lobby")
	await key(KEY_J)
	assert_eq(PlayerManager.slots.size(), 1)
	assert_eq(PlayerManager.slots[0].device, PlayerManager.KEYBOARD)
	await key(KEY_ENTER)
	await wait_screen(&"level_select")
	await key(KEY_SPACE)
	await wait_screen(&"level")
	await key(KEY_L)
	assert_null(Game.pause_menu, "dash does not pause")
	await key(KEY_ESCAPE)
	assert_not_null(Game.pause_menu)
	await key(KEY_ESCAPE)
	assert_null(Game.pause_menu)
	assert_false(get_tree().paused)
	await key(KEY_ESCAPE)
	await key(KEY_S)
	await key(KEY_J)
	await wait_screen(&"level")
	assert_false(get_tree().paused, "restart unpauses")


func test_stick_moves_focus_once_per_push() -> void:
	Game.goto_menu()
	await wait_screen(&"menu")
	await stick(JOY_AXIS_LEFT_Y, 0.9)
	assert_eq(focused_text(), "MENU_HOWTO")
	await stick(JOY_AXIS_LEFT_Y, 0.9)
	assert_eq(focused_text(), "MENU_SETTINGS")
	await stick(JOY_AXIS_LEFT_Y, -0.9)
	assert_eq(focused_text(), "MENU_HOWTO")


func test_settings_change_and_close() -> void:
	Game.goto_menu()
	await wait_screen(&"menu")
	await pad(JOY_BUTTON_DPAD_DOWN)
	await pad(JOY_BUTTON_DPAD_DOWN)
	await pad(JOY_BUTTON_A)
	var overlay := Game.screen.get_child(-1) as UiSettingsScreen
	assert_not_null(overlay)
	await pad(JOY_BUTTON_DPAD_LEFT)
	assert_eq(SaveManager.setting("music", 7), 6)
	for i in 6:
		await pad(JOY_BUTTON_DPAD_DOWN)
	await pad(JOY_BUTTON_DPAD_RIGHT)
	assert_eq(SaveManager.setting("language", "vi"), "en")
	assert_eq(TranslationServer.get_locale(), "en")
	await pad(JOY_BUTTON_B)
	assert_eq(focused_text(), "MENU_SETTINGS")
	assert_eq(Game.screen.find_children("*", "UiSettingsScreen", false, false).size(), 0)


func test_locked_level_does_not_start() -> void:
	PlayerManager.join(0)
	Game.goto_level_select()
	await wait_screen(&"level_select")
	await pad(JOY_BUTTON_DPAD_RIGHT)
	await pad(JOY_BUTTON_A)
	await frames(5)
	assert_eq(Game.screen_name, &"level_select")


func test_lost_controller_pauses_until_another_takes_over() -> void:
	PlayerManager.join(0)
	await Game.start_level("pho_sang")
	await wait_screen(&"level")
	PlayerManager.on_joy_connection_changed(0, false)
	await frames()
	assert_true(get_tree().paused)
	assert_true((Game.hud as UiHud).is_waiting_for_pad())
	await pad(JOY_BUTTON_A, 2)
	assert_false(get_tree().paused)
	assert_false((Game.hud as UiHud).is_waiting_for_pad())
	assert_eq(PlayerManager.slots[0].device, 2)


func test_takeover_while_pause_menu_is_open_keeps_the_menu() -> void:
	PlayerManager.join(0)
	await Game.start_level("pho_sang")
	await wait_screen(&"level")
	PlayerManager.on_joy_connection_changed(0, false)
	await pad(JOY_BUTTON_START, 1)
	assert_not_null(Game.pause_menu)
	await pad(JOY_BUTTON_A, 1)
	assert_eq(PlayerManager.slots[0].device, 1)
	assert_not_null(Game.pause_menu)
	assert_true(get_tree().paused)


func test_hud_follows_orders_clock_and_tutorial() -> void:
	PlayerManager.join(0)
	await Game.start_level("pho_sang")
	await wait_screen(&"level")
	var session := Game.session
	var hud := Game.hud as UiHud
	var queue: Object = session.get("queue")
	queue.call("add", "pho_bo")
	queue.call("add", "bun_bo")
	await frames()
	assert_eq(hud.tickets.size(), 2)
	queue.call("serve", 0, 50, 15)
	await frames()
	assert_eq(hud.tickets.size(), 1)
	session.emit_signal("countdown", 0)
	assert_eq(hud.countdown_number, 0)
	session.set("time_left", 29.2)
	await frames()
	assert_eq(hud.clock_text(), "0:30")
	assert_true(AudioManager.is_urgent())
	assert_eq(hud.tutorial.step, 0)
	(session.get("score") as Object).set("served_count", 1)
	await frames()
	assert_eq(hud.tutorial.step, -1)


func test_tutorial_only_on_first_level() -> void:
	PlayerManager.join(0)
	await Game.start_level("cho_dem")
	await wait_screen(&"level")
	assert_null((Game.hud as UiHud).tutorial)
	assert_eq(AudioManager.current_track(), &"night")


func test_every_level_loads_with_four_players() -> void:
	for device in 4:
		PlayerManager.join(device)
	for id: String in LevelConfig.all_ids():
		await Game.start_level(id)
		await wait_screen(&"level")
		assert_eq((Game.session.get("players") as Array).size(), 4, id)


func test_select_button_starts_from_the_lobby_after_a_moment() -> void:
	Game.goto_lobby()
	await wait_screen(&"lobby")
	await pad(JOY_BUTTON_A)
	assert_eq(PlayerManager.slots.size(), 1)
	await pad(JOY_BUTTON_A)
	assert_eq(Game.screen_name, &"lobby", "mashing the join button does not start")
	(Game.screen as UiLobby)._joined_at -= UiLobby.JOIN_GRACE_MS + 1
	await pad(JOY_BUTTON_A)
	await wait_screen(&"level_select")
	assert_eq(Game.screen_name, &"level_select")


func test_pad_lost_before_the_level_is_waited_for() -> void:
	PlayerManager.join(0)
	PlayerManager.join(1)
	PlayerManager.on_joy_connection_changed(1, false)
	await Game.start_level("pho_sang")
	await wait_screen(&"level")
	assert_true(get_tree().paused)
	assert_true((Game.hud as UiHud).is_waiting_for_pad())
	PlayerManager.on_joy_connection_changed(1, true)
	await pad(JOY_BUTTON_A, 1)
	assert_false(get_tree().paused)


func test_stick_held_while_walking_does_not_move_the_pause_menu() -> void:
	PlayerManager.join(0)
	await Game.start_level("pho_sang")
	await wait_screen(&"level")
	var e := InputEventJoypadMotion.new()
	e.device = 0
	e.axis = JOY_AXIS_LEFT_Y
	e.axis_value = 0.9
	await send(e)
	await pad(JOY_BUTTON_START)
	var menu := Game.pause_menu as UiScreen
	var first: Control = menu.focused()
	var again := e.duplicate() as InputEventJoypadMotion
	again.axis_value = 0.95
	await send(again)
	assert_eq(menu.focused(), first)
	await stick(JOY_AXIS_LEFT_Y, 0.0)
	await stick(JOY_AXIS_LEFT_Y, 0.9)
	assert_ne(menu.focused(), first, "a new push still works")


func test_quick_music_change_keeps_the_new_track_playing() -> void:
	AudioManager.play_music(&"menu")
	await wait_seconds(0.1)
	AudioManager.play_music(&"")
	AudioManager.play_music(&"day")
	await wait_seconds(0.9)
	assert_true(AudioManager._music[AudioManager._current].playing)
	assert_almost_eq(AudioManager._music[AudioManager._current].volume_db, AudioManager.MUSIC_DB, 0.5)


func test_target_frames_match_the_player_colours() -> void:
	for i: int in 4:
		var a: float = Player.COLORS[i].h
		var b: float = UiStyle.PLAYER_COLORS[i].h
		assert_lt(minf(absf(a - b), 1.0 - absf(a - b)), 0.08, "player %d" % (i + 1))
