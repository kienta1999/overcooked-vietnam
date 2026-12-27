extends "res://tests/ui/ui_test.gd"
## The fire banner of the HUD, the loading tips and what Visuals offers for a fire.

const FakeSession := preload("res://tests/fakes/fake_session.gd")


func _hud() -> UiHud:
	var session: Node = add_child_autofree(FakeSession.create("cho_dem", [PlayerSlot.new(0, -2)] as Array[PlayerSlot], 1))
	var hud := add_child_autofree(UiHud.new()) as UiHud
	hud.setup(session)
	return hud


func test_fire_banner_stays_until_the_fire_is_out() -> void:
	var hud := _hud()
	hud.session.event_changed.emit(&"fire", true)
	assert_true(hud.warnings.has(&"fire"))
	hud._process(10.0)
	assert_true(hud.warnings.has(&"fire"), "shown as long as anything burns")
	hud.session.event_changed.emit(&"fire", false)
	assert_false(hud.warnings.has(&"fire"))


func test_fire_banner_shares_the_screen_and_comes_first() -> void:
	var hud := _hud()
	hud.session.event_changed.emit(&"blackout", true)
	hud.session.event_changed.emit(&"fire", true)
	assert_eq(hud.banner_order(), [&"fire", &"blackout"])
	assert_gte(hud._banner.size.y, UiHud.BANNER_STEP * 2.0)
	hud.session.event_changed.emit(&"blackout", false)
	assert_eq(hud.banner_order(), [&"fire"])


func test_fire_banner_has_its_line() -> void:
	assert_eq(UiHud.EVENT_KEYS[&"fire"], ["EVENT_FIRE_ON", "EVENT_FIRE_ON"])
	TranslationServer.set_locale("vi")
	assert_eq(String(TranslationServer.translate("EVENT_FIRE_ON")), "Cháy bếp! Lấy bình xịt!")


func test_banner_shows_the_button_to_whoever_has_the_extinguisher() -> void:
	var slots: Array[PlayerSlot] = [PlayerSlot.new(0, -1)]
	var s: GameSession = add_child_autofree(GameSession.create("cho_dem", slots, 1))
	var hud := add_child_autofree(UiHud.new()) as UiHud
	hud.setup(s)
	assert_null(hud.fire_holder())
	s.players[0].set_held(s.fires.extinguisher)
	assert_eq(hud.fire_holder(), slots[0])
	assert_eq(String(TranslationServer.get_translation_object("vi").get_message("EVENT_FIRE_SPRAY")), "Giữ để xịt tắt lửa!")


func test_loading_picks_among_five_tips() -> void:
	var seen := {}
	for i: int in 100:
		seen[UiLoading.tip_key("level_%d" % i)] = true
	assert_eq(seen.size(), 5)
	assert_true(seen.has("TIP_5"))


func test_fire_art_is_built_and_eases() -> void:
	var fire := add_child_autofree(Visuals.fire()) as FireVisual
	fire.set_strength(1.0)
	fire.advance(0.05)
	assert_between(fire.shown_strength(), 0.01, 0.5, "it grows, not pops")
	fire.advance(1.0)
	assert_eq(fire.shown_strength(), 1.0)
	fire.set_strength(0.0)
	fire.advance(1.0)
	assert_eq(fire.shown_strength(), 0.0)
	var spray := add_child_autofree(Visuals.spray()) as SprayVisual
	assert_false(spray.is_active())
	spray.set_active(true)
	assert_true(spray.is_active())
	var bottle: Node3D = autofree(Visuals.extinguisher())
	assert_gt(ArtLib.meshes(bottle).size(), 0)
	var stand: Node3D = autofree(Visuals.station("M"))
	assert_almost_eq((stand.get_node("Top") as Node3D).position.y, 0.9, 0.001)


func test_every_burnt_ingredient_looks_burnt() -> void:
	var items: Dictionary = (load("res://data/items.json") as JSON).data
	for id: String in items:
		for cut: String in (["whole", "chopped"] if items[id]["chop"] else ["whole"]):
			var burnt: Node3D = autofree(Visuals.item("%s:%s:burnt" % [id, cut]))
			var raw: Node3D = autofree(Visuals.item("%s:%s:raw" % [id, cut]))
			assert_ne(ArtLib.meshes(burnt)[0].mesh, ArtLib.meshes(raw)[0].mesh, "%s %s" % [id, cut])
