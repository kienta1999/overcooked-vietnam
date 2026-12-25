extends "res://tests/ui/ui_test.gd"
## Tickets, dish versions, missing art and the first-level tutorial.


func test_every_dish_fits_its_ticket() -> void:
	for id: String in UiData.recipes():
		if UiData.recipes()[id].vessel == "roll":
			continue
		var parts := UiData.ticket_parts(id)
		assert_between(parts.size(), 1, 5, id)
		assert_between(UiData.tier(id), 1, 3, id)
		# each icon keeps at least 46 px
		assert_true(parts.size() * 46.0 <= UiTicket.width_for(id) - 16.0, id)


func test_five_full_tickets_push_the_event_banner_below() -> void:
	PlayerManager.join(0)
	await Game.start_level("pho_sang")
	await wait_screen(&"level")
	var hud := Game.hud as UiHud
	var queue: Object = Game.session.get("queue")
	queue.call("add", "pho_khong")
	await frames()
	var high: float = hud._banner.offset_top
	for i in 4:
		queue.call("add", "hu_tieu")
	await frames()
	assert_gt(hud._banner.offset_top, high)
	var xs: Array[float] = []
	for ticket: UiTicket in hud.tickets.values():
		xs.append(ticket.target_x)
	assert_eq(xs, [0.0, 244.0, 512.0, 780.0, 1048.0])


func test_missing_art_draws_a_lettered_token() -> void:
	var canvas := UiCanvas.new(func(c: UiCanvas) -> void:
		for id: String in UiData.recipes():
			UiData.draw_dish(c, Vector2(60, 60), 64.0, id)
			for part: String in UiData.recipe_parts(id):
				UiData.draw_part(c, Vector2(60, 60), 40.0, part)
		UiData.draw_dish(c, Vector2(60, 60), 64.0, "no_such_dish")
		UiData.draw_part(c, Vector2(60, 60), 40.0, "no_such_part:chopped:raw"), Rect2(0, 0, 200, 200))
	add_child_autofree(canvas)
	await frames(3)
	assert_true(UiData.is_whisked("trung:chopped:raw"))
	assert_false(UiData.is_whisked("hanh:chopped:raw"))


func test_tutorial_teaches_plain_pho_then_beef_then_scallion() -> void:
	PlayerManager.join(0)
	await Game.start_level("pho_sang")
	await wait_screen(&"level")
	var session := Game.session
	var tutorial := (Game.hud as UiHud).tutorial
	var queue: Object = session.get("queue")
	var player: Object = (session.get("players") as Array)[0]
	var fake: GDScript = load(FAKE)
	queue.call("add", "pho_khong")
	await frames()
	assert_eq(tutorial.step, 0)
	assert_eq(tutorial.lesson, "")
	var bowl: RefCounted = fake.FakeDish.new()
	bowl.parts.assign(["banh_pho:whole:cooked", "nuoc_pho"])
	player.set("held", bowl)
	await frames()
	assert_eq(tutorial.step, 4, "only serving is left, no chopping yet")
	(session.get("score") as Object).set("served_count", 1)
	queue.call("serve", 0, 30, 0)
	await frames()
	assert_eq(tutorial.step, -1)
	assert_eq(tutorial.lesson, "")
	queue.call("add", "pho_bo_khong_rau")
	await frames()
	assert_eq(tutorial.lesson, "thit_bo")
	assert_true(tutorial.visible)
	player.set("held", fake.FakeItem.new("thit_bo:chopped:raw"))
	await frames()
	assert_eq(tutorial.lesson, "")
	queue.call("add", "pho_bo")
	await frames()
	assert_eq(tutorial.lesson, "hanh")
	player.set("held", fake.FakeItem.new("hanh:chopped:raw"))
	await frames()
	assert_eq(tutorial.lesson, "")
	tutorial._process(UiTutorial.PRAISE + 1.0)
	assert_false(tutorial.visible)
