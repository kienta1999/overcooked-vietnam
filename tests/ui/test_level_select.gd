extends "res://tests/ui/ui_test.gd"
## The scrolling street of ten shops and the boss.


func _open() -> UiLevelSelect:
	PlayerManager.join(0)
	Game.goto_level_select()
	await wait_screen(&"level_select")
	await frames()
	return Game.screen as UiLevelSelect


func _assert_on_screen(select: UiLevelSelect, what: String) -> void:
	var card := select.focused() as UiLevelCard
	assert_not_null(card, what)
	var view := Rect2(Vector2.ZERO, select.get_viewport_rect().size)
	# the drawn card includes the focus scale and the number disc above it
	var drawn: Rect2 = card.get_global_transform_with_canvas() * Rect2(0, -34, UiLevelCard.W, UiLevelCard.H + 34)
	assert_true(view.encloses(drawn), "%s: card %d at %s" % [what, card.number, drawn])


func _number(select: UiLevelSelect) -> int:
	return (select.focused() as UiLevelCard).number


func _point_at(card: Control, local: Vector2) -> Vector2:
	return card.get_viewport().get_screen_transform() * (card.get_global_transform_with_canvas() * local)


func _mouse_move(at: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.position = at
	e.global_position = at
	await send(e)


func _click(at: Vector2, button: MouseButton = MOUSE_BUTTON_LEFT) -> void:
	for down: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = button
		e.position = at
		e.global_position = at
		e.pressed = down
		await send(e)


func test_eleven_cards_do_not_overlap() -> void:
	var select := await _open()
	assert_eq(select.cards.size(), 11)
	for i in 11:
		for j in range(i + 1, 11):
			var a := Rect2(select.cards[i].position, select.cards[i].size)
			assert_false(a.intersects(Rect2(select.cards[j].position, select.cards[j].size)), "%d %d" % [i, j])


func test_pad_and_keys_walk_all_eleven_with_focus_on_screen() -> void:
	var select := await _open()
	assert_eq(_number(select), 1)
	_assert_on_screen(select, "open")
	for n in range(2, 12):
		await pad(JOY_BUTTON_DPAD_RIGHT)
		assert_eq(_number(select), n)
		_assert_on_screen(select, "pad right")
	assert_gt(select.scroll, 0.0)
	await pad(JOY_BUTTON_DPAD_RIGHT)
	assert_eq(_number(select), 1, "wraps to the start")
	_assert_on_screen(select, "wrap forward")
	await key(KEY_A)
	assert_eq(_number(select), 11, "wraps to the end")
	_assert_on_screen(select, "wrap back")
	for n in range(10, 0, -1):
		await key(KEY_LEFT)
		assert_eq(_number(select), n)
		_assert_on_screen(select, "key left")
	for i in 6:
		await stick(JOY_AXIS_LEFT_X, 0.9)
		_assert_on_screen(select, "stick")
	assert_eq(_number(select), 7)


func test_down_reaches_back_and_returns_to_the_same_shop() -> void:
	var select := await _open()
	for i in 6:
		await pad(JOY_BUTTON_DPAD_RIGHT)
	await pad(JOY_BUTTON_DPAD_DOWN)
	assert_eq(focused_text(), "MENU_BACK")
	await pad(JOY_BUTTON_DPAD_UP)
	assert_eq(_number(select), 7)


func test_opens_scrolled_to_the_newest_shop() -> void:
	for id: String in LevelConfig.all_ids().slice(0, 7):
		SaveManager.record({"level_id": id, "stars": 1, "money": 100})
	var select := await _open()
	assert_eq(_number(select), 8)
	_assert_on_screen(select, "open late")
	assert_true(select.prev_button.visible)


func test_click_on_a_scrolled_card_starts_it() -> void:
	SaveManager.set_setting("unlock_all", true)
	var select := await _open()
	for i in 8:
		await pad(JOY_BUTTON_DPAD_RIGHT)
	await get_tree().create_timer(0.8).timeout
	var card := select.cards[7]
	assert_true(select.is_card_visible(card))
	var before := select.scroll
	await _mouse_move(_point_at(card, card.size / 2.0))
	assert_eq(_number(select), 8, "hover focuses")
	await frames(10)
	assert_almost_eq(select.scroll, before, 1.0, "the street holds still under the mouse")
	await _click(_point_at(card, card.size / 2.0))
	await wait_screen(&"level")
	assert_eq(Game.level_id, LevelConfig.all_ids()[7])


func test_click_on_a_cut_off_card_only_scrolls_to_it() -> void:
	SaveManager.set_setting("unlock_all", true)
	var select := await _open()
	var card := select.cards[4]
	assert_false(select.is_card_visible(card))
	await _click(_point_at(card, Vector2(34, 200)))
	await get_tree().create_timer(0.8).timeout
	assert_eq(Game.screen_name, &"level_select")
	assert_eq(_number(select), 5)
	assert_true(select.is_card_visible(card))


func test_wheel_and_arrows_stop_at_the_ends() -> void:
	var select := await _open()
	var middle := _point_at(select.stage, Vector2(960, 870))
	await _click(middle, MOUSE_BUTTON_WHEEL_UP)
	assert_eq(_number(select), 1)
	for i in 13:
		await get_tree().create_timer(0.1).timeout
		await _click(middle, MOUSE_BUTTON_WHEEL_DOWN)
		_assert_on_screen(select, "wheel")
	assert_eq(_number(select), 11)
	await frames(2)
	await get_tree().create_timer(0.8).timeout
	assert_false(select.next_button.visible)
	assert_true(select.prev_button.visible)
	await _click(_point_at(select.prev_button, select.prev_button.size / 2.0))
	assert_eq(_number(select), 10)


func test_card_shows_the_fullest_version_of_each_dish() -> void:
	assert_eq(UiData.family_dishes(["pho_khong", "pho_bo_khong_rau", "pho_bo", "ca_phe_den", "ca_phe_sua_da"]),
		["pho_bo", "ca_phe_sua_da"])
	assert_eq(UiData.family_dishes(["goi_cuon_rau", "bun_bo_cha"]), ["goi_cuon_rau", "bun_bo_cha"])


func test_scenery_is_not_culled_when_scrolled() -> void:
	var select := await _open()
	var scenery := select.street.get_child(0) as UiStreet
	for i in 11:
		var view := Rect2(Vector2.ZERO, select.get_viewport_rect().size)
		assert_true(scenery.get_global_rect().encloses(view), "shop %d: %s in %s" % [i + 1, view, scenery.get_global_rect()])
		await pad(JOY_BUTTON_DPAD_RIGHT)
