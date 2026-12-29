extends "res://tests/ui/ui_test.gd"
## The boss level as the menus and the HUD show it, with a staged fight.

const FakeSession := preload("res://tests/fakes/fake_session.gd")
const BOSS := "chan_tinh"


func _session(level: String, players: int = 4) -> FakeSession:
	var slots: Array[PlayerSlot] = []
	for i in players:
		slots.append(PlayerSlot.new(i, -2))
	return add_child_autofree(FakeSession.create(level, slots)) as FakeSession


func _hud(session: FakeSession) -> UiHud:
	var hud := UiHud.new()
	hud.setup(session)
	return add_child_autofree(hud) as UiHud


func _rect(c: Control) -> Rect2:
	return Rect2(c.position, c.size)


func _result(stars: int, fed: int, left: float) -> Dictionary:
	return {"level_id": BOSS, "money": 300, "stars": stars, "thresholds": [0, 25, 55], "served": fed, "expired": 2,
		"tips": 40, "players": 2, "boss": {"fed": fed, "need": 13, "left": left, "star_left": [0, 25, 55],
		"won": stars > 0}}


func test_the_boss_level_is_the_last_one() -> void:
	assert_eq(LevelConfig.all_ids().size(), 11)
	assert_eq(LevelConfig.all_ids()[-1], BOSS)
	assert_true(UiData.is_boss(BOSS))
	assert_false(UiData.is_boss("sai_gon"))
	assert_false(UiData.is_boss("no_such_level"))


func test_other_levels_have_no_boss_bar() -> void:
	var hud := _hud(_session("cho_dem"))
	hud.session.event_changed.emit(&"blackout", true)
	await frames()
	assert_null(hud.boss_bar)
	assert_null(hud.boss_fight())
	assert_eq(hud.boss_text(), "")


func test_bar_counts_the_dishes_and_marks_the_courses() -> void:
	var session := _session(BOSS)
	var hud := _hud(session)
	await frames()
	assert_not_null(hud.boss_bar)
	var need := int((session.level.boss.need as Array)[3])
	assert_eq(hud.boss_text(), "0 / %d" % need)
	assert_eq(hud.boss_notches().size(), 2)
	assert_almost_eq(hud.boss_notches()[0], float(session.boss.fight.starts[1]) / need, 0.001)
	session.feed(9)
	assert_eq(hud.boss_text(), "9 / %d" % need)
	await get_tree().create_timer(1.5).timeout
	assert_almost_eq(hud.boss_fill, 9.0 / need, 0.001)


func test_five_tickets_stay_clear_of_the_bar_and_banners() -> void:
	var session := _session(BOSS)
	var hud := _hud(session)
	var weights: Array = session.level.weights.keys()
	weights.sort_custom(func(a: String, b: String) -> bool: return UiTicket.width_for(a) > UiTicket.width_for(b))
	for i in 5:
		session.queue.add(str(weights[i]))
	session.event_warning.emit(&"slam")
	session.event_warning.emit(&"leak")
	await get_tree().create_timer(0.8).timeout
	var bar := _rect(hud.boss_bar)
	var first := Rect2(hud._banner.position, Vector2(580, 84))
	var second := Rect2(hud._banner_more.position, Vector2(580, 84))
	assert_gte(first.position.y, bar.end.y, "the banner is under the bar")
	assert_lte(first.end.y, 250.0, "and above the ogre's head")
	assert_gte(second.position.y, UiHud.MARGIN.y + UiTicket.H, "the second one is under the tickets")
	assert_lt(second.end.x, 1100.0, "and left of the ogre")
	for ticket: UiTicket in hud.tickets.values():
		var drawn := Rect2(UiHud.MARGIN + Vector2(ticket.target_x, 0), ticket.size)
		for other: Rect2 in [bar, first, second]:
			assert_false(drawn.intersects(other), "%s %s over %s" % [ticket.recipe_id, drawn, other])


func test_new_events_have_banners() -> void:
	var hud := _hud(_session(BOSS))
	for id: StringName in [&"slam", &"breath", &"angry", &"course"]:
		assert_true(UiHud.EVENT_KEYS.has(id), id)
	hud.session.event_warning.emit(&"slam")
	hud.session.event_changed.emit(&"slam", true)
	assert_true(hud.warnings[&"slam"].active)
	hud.session.event_changed.emit(&"slam", false)
	assert_false(hud.warnings.has(&"slam"))


func test_breath_warning_gives_way_to_the_fire() -> void:
	var hud := _hud(_session(BOSS))
	hud.session.event_warning.emit(&"breath")
	hud._process(2.0)
	assert_true(hud.warnings.has(&"breath"))
	hud.session.event_changed.emit(&"fire", true)
	assert_eq(hud.banner_order(), [&"fire"])
	hud.session.event_warning.emit(&"breath")
	hud._process(UiHud.BREATH_TIME + 0.1)
	assert_false(hud.warnings.has(&"breath"), "nothing new caught fire, it still goes")


func test_banners_go_when_the_fight_is_over() -> void:
	var session := _session(BOSS)
	var hud := _hud(session)
	session.event_changed.emit(&"leak", true)
	session.feed(session.boss.fight.need)
	await frames()
	assert_true(hud.warnings.is_empty())


func test_results_of_a_won_feast() -> void:
	var results := UiResults.new()
	results.result = _result(2, 13, 31.9)
	add_child_autofree(results)
	await frames()
	assert_eq(results.title_key(), "RESULT_BOSS_WIN")
	assert_eq([results.star_text(0), results.star_text(1), results.star_text(2)], ["0:00", "0:25", "0:55"])
	var rows := results.rows(1.0)
	assert_eq([rows[0][0], rows[0][1]], ["RESULT_FED", "13 / 13"])
	assert_eq([rows[1][0], rows[1][1]], ["RESULT_LEFT", "0:31"], "never more than was reached")
	assert_eq([rows[2][0], rows[2][1]], ["RESULT_TIPS", "40k"])
	results._finish_animation()
	assert_false(results.next_button.visible, "nothing comes after the ogre")


func test_results_of_a_lost_feast() -> void:
	var results := UiResults.new()
	results.result = _result(0, 11, 0.0)
	add_child_autofree(results)
	await frames()
	assert_eq(results.title_key(), "RESULT_BOSS_LOSE")
	assert_eq(results.rows(1.0)[0][1], "11 / 13")
	assert_eq(results.rows(1.0)[1][1], "0:00")


func test_results_of_a_shop_are_as_before() -> void:
	var results := UiResults.new()
	results.result = {"level_id": "sai_gon", "money": 300, "stars": 1, "thresholds": [100, 400, 500], "served": 7,
		"expired": 1, "tips": 20}
	add_child_autofree(results)
	await frames()
	assert_eq(results.title_key(), "RESULT_WIN")
	assert_eq(results.star_text(1), "400k")
	assert_eq(results.rows(1.0).map(func(row: Array) -> String: return row[0]),
		["RESULT_SERVED", "RESULT_TIPS", "RESULT_EXPIRED"])


func test_opens_after_the_last_shop_and_keeps_its_stars() -> void:
	assert_false(SaveManager.is_unlocked(BOSS))
	SaveManager.record({"level_id": "sai_gon", "stars": 1, "money": 100})
	assert_true(SaveManager.is_unlocked(BOSS))
	SaveManager.record(_result(3, 13, 60.0))
	SaveManager.record(_result(0, 4, 0.0))
	SaveManager.load_data()
	assert_eq(SaveManager.best_stars(BOSS), 3)
	assert_eq(SaveManager.best_money(BOSS), 300)


func test_the_map_ends_with_a_signpost_and_a_dark_card() -> void:
	SaveManager.set_setting("unlock_all", true)
	PlayerManager.join(0)
	Game.goto_level_select()
	await wait_screen(&"level_select")
	var select := Game.screen as UiLevelSelect
	var card := select.cards[-1]
	assert_true(card.boss)
	assert_false(select.cards[-2].boss)
	assert_eq(card._dishes.size(), 4, "one of each family")
	var post: Dictionary = select._signs[-1]
	assert_eq(post.boards[0][0], "SELECT_FINALE")
	assert_between(float(post.x), select.cards[-2].position.x + UiLevelCard.W, card.position.x)


func test_eleven_dots_fit_between_the_arrows_in_every_language() -> void:
	PlayerManager.join(0)
	Game.goto_level_select()
	await wait_screen(&"level_select")
	var select := Game.screen as UiLevelSelect
	for code: String in UiLanguage.CODES:
		TranslationServer.set_locale(code)
		UiStyle.use_language(code)
		select._strip.queue_redraw()
		await frames(3)
		assert_gt(select.strip_plate.size.x, 0.0, code)
		assert_gt(select.strip_plate.position.x, select.prev_button.position.x + select.prev_button.size.x - 8.0, code)
		assert_lt(select.strip_plate.end.x, select.next_button.position.x + 8.0, code)
	UiStyle.use_language("vi")


func test_loading_always_says_to_run_from_the_red_ring() -> void:
	assert_eq(UiLoading.tip_key(BOSS), "TIP_BOSS")
	assert_ne(UiLoading.tip_key("sai_gon"), "TIP_BOSS")


func test_the_boss_level_starts_from_the_menus() -> void:
	PlayerManager.join(0)
	await Game.start_level(BOSS)
	await wait_screen(&"level")
	await frames()
	assert_eq((Game.hud as UiHud).boss_text(), "0 / %d" % int((Game.session.get("level").boss.need as Array)[0]))
