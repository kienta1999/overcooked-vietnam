extends "res://tests/ui/ui_test.gd"
## The first-ticket flag, the combo badge, tip lines, the switch hint and the new texts.

const FakeSession := preload("res://tests/fakes/fake_session.gd")


func _session(duo: bool = false, level: String = "cho_dem") -> FakeSession:
	var slot := PlayerSlot.new(0, -1)
	slot.partner = 1 if duo else -1
	var s := FakeSession.create(level, [slot] as Array[PlayerSlot]) as FakeSession
	add_child_autofree(s)
	return s


func _hud(s: Node) -> UiHud:
	var hud := add_child_autofree(UiHud.new()) as UiHud
	hud.setup(s)
	return hud


func _tickets(hud: UiHud) -> Array:
	return hud.tickets.values()


func test_the_flag_follows_the_first_ticket() -> void:
	var s := _session()
	var hud := _hud(s)
	for id: String in ["pho_bo", "bun_bo", "pho_bo"]:
		s.queue.add(id)
	hud._process(0.1)
	var t := _tickets(hud)
	assert_eq(t.map(func(x: UiTicket) -> bool: return x.first), [true, false, false])
	s.queue.serve(0, 30, 5)
	hud._process(0.1)
	assert_eq(_tickets(hud).map(func(x: UiTicket) -> bool: return x.first), [true, false])
	assert_true((t[0] as UiTicket).first, "the one leaving keeps its flag")
	assert_eq((_tickets(hud)[0] as UiTicket), t[1])


func test_badge_grows_to_four_and_breaks() -> void:
	var s := _session()
	var hud := _hud(s)
	for i in 8:
		s.queue.add("pho_bo")
	var seen: Array[int] = []
	for i in 5:
		s.queue.serve(0, 30, 4)
		hud._process(0.05)
		seen.append(hud.factor)
	assert_eq(seen, [1, 2, 3, 4, 4])
	assert_eq(hud.lost_factor, 0)
	s.queue.serve(1, 30, 4)
	hud._process(0.05)
	assert_eq(hud.factor, 1)
	assert_eq(hud.lost_factor, 4, "the broken badge falls off")
	hud._process(UiHud.LOST_TIME + 0.1)
	assert_eq(hud.lost_factor, 0)


func test_an_expired_order_breaks_the_badge() -> void:
	var s := _session()
	var hud := _hud(s)
	for i in 3:
		s.queue.add("pho_bo")
	s.queue.serve(0, 30, 4)
	s.queue.serve(0, 30, 8)
	hud._process(0.05)
	s.queue.expire(0)
	hud._process(0.05)
	assert_eq([hud.factor, hud.lost_factor], [1, 2])


func test_badge_and_money_stay_within_the_old_plate() -> void:
	assert_lte(UiHud.BADGE_PLATE.end.x, 332.0)
	assert_eq(UiHud.BADGE_PLATE.position.y, UiHud.MONEY_PLATE.position.y)
	assert_eq(UiHud.BADGE_PLATE.size.y, UiHud.MONEY_PLATE.size.y)


func test_tip_line_says_the_factor() -> void:
	var s := _session()
	var hud := _hud(s)
	for i in 4:
		s.queue.add("pho_bo")
	hud._process(0.01)
	s.queue.serve(0, 30, 4)
	hud._process(0.01)
	var lines: Array = hud._floaters.map(func(f: Dictionary) -> String: return f.text)
	assert_has(lines, tr("HUD_TIP") % "4k")
	s.queue.serve(0, 30, 8)
	s.queue.serve(0, 30, 12)
	hud._process(0.01)
	lines = hud._floaters.map(func(f: Dictionary) -> String: return f.text)
	assert_has(lines, "Tip x3 +12k")
	s.queue.serve(0, 30, 0)
	var before := hud._floaters.size()
	hud._process(0.01)
	assert_eq(hud._floaters.size(), before, "no tip, no line")


## A session from before the combo and the second cook: nothing extra is shown.
func test_a_session_without_combo_or_duo_is_fine() -> void:
	var slots: Array[PlayerSlot] = [PlayerSlot.new(0, -2)]
	var s: GameSession = add_child_autofree(GameSession.create("cho_dem", slots, 1))
	var hud := _hud(s)
	hud._process(0.1)
	if s.queue.get("combo") == null:
		assert_eq(hud.factor, 1)
	assert_false(hud.switch_hint.visible)


func test_switch_hint_goes_after_two_switches() -> void:
	var s := _session(true)
	var hud := _hud(s)
	hud._process(0.1)
	assert_true(hud.switch_hint.visible)
	s.duo.switch_cook()
	hud._process(0.1)
	assert_true(hud.switch_hint.visible)
	s.duo.switch_cook()
	hud._process(0.1)
	assert_false(hud.switch_hint.visible)
	assert_false(_hud(_session()).switch_hint.visible, "one cook: no hint")


func test_switch_hint_stands_above_the_tutorial() -> void:
	var s := _session(true, "pho_sang")
	var hud := _hud(s)
	await frames()
	assert_true(hud.tutorial.visible)
	assert_lte(hud.switch_hint.offset_bottom, hud.tutorial.offset_top)
	hud.tutorial.process_mode = Node.PROCESS_MODE_DISABLED
	hud.tutorial.visible = false
	hud._process(0.1)
	assert_eq(hud.switch_hint.offset_bottom, -UiHud.MARGIN.y)


func test_results_say_how_many_were_in_order() -> void:
	var results := UiResults.new()
	results.result = {"level_id": "pho_sang", "served": 5, "in_order": 3}
	assert_eq(results.in_order_text(), "3 món đúng thứ tự")
	results.result = {"level_id": "pho_sang", "served": 5}
	assert_eq(results.in_order_text(), "")
	results.free()


func test_switch_button_of_each_pad() -> void:
	assert_eq(UiGlyph.SHOULDER, {"ps": "L1", "xbox": "LB"})
	assert_eq(UiGlyph.KB_LABELS["switch"], "Q")
	assert_eq(UiHowTo.ACTIONS.size(), 7)
	assert_eq(UiHowTo.ACTIONS[5], ["switch", "CTRL_SWITCH"])


func test_how_to_rows_and_rules_do_not_meet() -> void:
	var last_row := UiHowTo.ROW_TOP + (UiHowTo.ACTIONS.size() - 1) * UiHowTo.ROW_STEP
	assert_lt(last_row + 26.0, UiHowTo.RULES_HEAD - 26.0)
	assert_lt(UiHowTo.RULE_TOP + 3 * UiHowTo.RULE_STEP + 20.0, 905.0 - 20.0, "clear of the buttons")


func _width(font: Font, key: String, px: int) -> float:
	var text := tr(key)
	if text.contains("%s"):
		text = text % ([4, "99k"] if text.contains("%d") else ["99k"])
	elif text.contains("%d"):
		text = text % 88
	return font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x


## Every new text fits its place at full size, so none is squeezed, in all six languages.
func test_new_texts_fit_in_every_language() -> void:
	for code: String in UiLanguage.CODES:
		TranslationServer.set_locale(code)
		UiStyle.use_language(code)
		var places: Array = [
			["CTRL_SWITCH", UiStyle.body_font(), 30, 610.0], ["HOWTO_4", UiStyle.soft_font(), 28, 1000.0],
			["HINT_LOOK", UiStyle.body_font(), 26, 290.0], ["LOBBY_ONE", UiStyle.heavy_font(), 24, 127.0],
			["LOBBY_TWO", UiStyle.heavy_font(), 24, 127.0], ["HUD_SWITCH", UiStyle.heavy_font(), 30, 420.0],
			["HUD_TIP_X", UiStyle.title_font(), 40, 330.0], ["TIP_6", UiStyle.soft_font(), 32, 1500.0],
			["RESULT_IN_ORDER", UiStyle.soft_font(), 26, 700.0 - _width(UiStyle.body_font(), "RESULT_SERVED", 34)]]
		for i in PlayerSlot.LOOKS:
			places.append(["CHEF_%d" % i, UiStyle.title_font(), 30, 152.0])
		for place: Array in places:
			assert_lte(_width(place[1], place[0], place[2]), place[3], "%s %s" % [code, place[0]])
	TranslationServer.set_locale("vi")
	UiStyle.use_language("vi")
