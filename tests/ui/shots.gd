extends Node
## Screenshot tour of every screen:
## gd_render --resolution 1920x1080 res://tests/ui/shots.tscn -- <out_dir> [lang] [menus|play|hud|cooks|combo|texts|boss|bosshud]
## Software rendering is slow: "menus" and "play" are each half of the tour, "hud" is "play" without the staged tickets.
## "cooks" is the lobby, "combo" the HUD and results with a combo and two cooks, "texts" a few of both
## for checking a language. "boss" is everything of the boss level with a staged fight, "bosshud" only
## its HUD, for other window shapes.

const FakeSession := preload("res://tests/fakes/fake_session.gd")

var out := "/tmp/shots"


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	process_mode = Node.PROCESS_MODE_ALWAYS
	SaveManager.path = out + "/save.json"
	DirAccess.remove_absolute(SaveManager.path)
	SaveManager.load_data()
	SaveManager.record({"level_id": "pho_sang", "stars": 3, "money": 355})
	SaveManager.record({"level_id": "xe_banh_mi", "stars": 2, "money": 190})
	SaveManager.set_setting("language", args[1] if args.size() > 1 else "vi")
	Game.transition_time = 0.0
	PlayerManager.name_override[0] = "PS5 Controller"
	_run.call_deferred()


func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func order(s: Node, id: String, total: float, left: float) -> void:
	s.queue._add(id)
	var o: Order = s.queue.orders[-1]
	o.time_total = total
	o.time_left = left


func serve(s: Node, index: int) -> void:
	s.queue.try_serve(s.queue.orders[index].recipe_id)


func expire(s: Node, index: int) -> void:
	var o: Order = s.queue.orders[index]
	s.queue.orders.remove_at(index)
	s.queue.order_expired.emit(o)


func shot(name_: String) -> void:
	get_viewport().disable_3d = false
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, name_])
	get_viewport().disable_3d = true  # keeps the waits between shots short on a software renderer
	print("shot ", name_)


func _run() -> void:
	var part: String = OS.get_cmdline_user_args()[2] if OS.get_cmdline_user_args().size() > 2 else ""
	if part in ["boss", "bosshud"]:
		await _boss(part == "boss")
		get_tree().quit()
		return
	if part in ["cooks", "combo", "texts"]:
		if part != "combo":
			await _cooks(part == "texts")
		if part != "cooks":
			await _combo(part == "texts")
		get_tree().quit()
		return
	if part not in ["play", "hud"]:
		await _menus()
	if part == "menus":
		get_tree().quit()
		return
	PlayerManager.join(0)
	PlayerManager.join(-1)
	Game.goto_level_select()
	await wait(0.6)
	var loading := UiLoading.new()
	loading.level_id = "cho_dem"
	get_tree().root.add_child(loading)
	loading.z_index = 10
	Game.screen.visible = false
	await wait(0.6)
	await shot("08_loading")
	loading.queue_free()
	while PlayerManager.slots.size() > 2:
		PlayerManager.remove(PlayerManager.slots[-1])
	await Game.start_level("pho_sang")
	while Game.screen_name != &"level":
		await get_tree().process_frame
	var s := Game.session
	s.countdown.emit(3)
	await wait(0.4)
	await shot("09_countdown")
	s.countdown.emit(0)
	s.queue._next_in = INF  # only the orders staged here
	while not s.queue.orders.is_empty():
		expire(s, 0)
	if part != "hud":
		await _tickets(s)
	order(s, "pho_bo", 90, 84)
	order(s, "bun_bo", 100, 55)
	order(s, "banh_mi_thit", 75, 30)
	order(s, "goi_cuon_tom", 90, 14)
	order(s, "ca_phe_sua_da", 60, 9)
	s.score.money = 120
	await wait(1.6)
	await shot("10_hud")
	s.time_left = 24.0
	s.event_warning.emit(&"leak")
	s.event_changed.emit(&"blackout", true)
	serve(s, 0)
	s.score.money = 185
	expire(s, 3)
	await wait(0.25)
	await shot("11_hud_events")
	s.event_changed.emit(&"blackout", false)
	await wait(1.5)
	PlayerManager.on_joy_connection_changed(0, false)
	await wait(0.4)
	await shot("12_reconnect")
	PlayerManager.takeover(3)
	Game.open_pause()
	await wait(0.4)
	await shot("13_pause")
	Game.close_pause()
	s._finish()  # the real session has no public way to end early
	await wait(0.9)
	await shot("14_results_counting")
	await wait(2.2)
	await shot("15_results")
	get_tree().quit()


func _tickets(s: Node) -> void:
	order(s, "pho_khong", 70, 60)
	await wait(1.4)
	await shot("10_tutorial_first")
	s.score.served_count = 1
	serve(s, 0)
	await wait(0.5)
	order(s, "pho_bo_khong_rau", 80, 75)
	await wait(1.4)
	await shot("10_tutorial_beef")
	expire(s, 0)
	await wait(1.0)
	for batch: Array in [["hu_tieu", "com_ga", "banh_mi_thit", "com_tam", "goi_cuon_tom"],
			["banh_cuon", "che_sau_rieng", "ca_phe_trung", "mi_quang", "banh_xeo"],
			["bun_cha", "nem_lui", "com_tam_suon", "goi_cuon_rau", "ca_phe_den"],
			["pho_khong", "pho_bo_khong_rau", "pho_bo", "banh_mi_pate", "banh_mi_cha"]]:
		for id: String in batch:
			order(s, id, 100, 80)
		await wait(1.6)
		await shot("10_tickets_%s" % batch[0])
		while not s.queue.orders.is_empty():
			expire(s, 0)
		await wait(1.0)


func _menus() -> void:
	Game.goto_menu()
	await wait(0.8)
	await shot("01_title")
	Game.screen.call("_open_settings")
	await wait(0.4)
	await shot("02_settings")
	(Game.screen.get_child(-1) as UiOverlay).back()
	Game.screen.call("_open_howto")
	await wait(0.4)
	await shot("03_howto")
	Game.screen.get_child(-1).call("_open_dishes")
	await wait(0.4)
	await shot("03_howto_dishes")
	(Game.screen.get_child(-1).get_child(-1) as UiOverlay).back()
	(Game.screen.get_child(-1) as UiOverlay).back()
	Game.screen.call("_open_howto")
	Game.goto_lobby()
	await wait(0.5)
	await shot("04_lobby_empty")
	PlayerManager.join(0)
	PlayerManager.join(-1)
	UiInput.last_device = 0
	await wait(1.0)
	await shot("05_lobby_two")
	PlayerManager.join(1)
	PlayerManager.join(2)
	await wait(1.0)
	await shot("06_lobby_four")
	Game.goto_level_select()
	await wait(0.6)
	await shot("07_level_select")
	var select := Game.screen as UiLevelSelect
	for n: int in [3, 5, 7, 9]:
		select._centre = true
		select.focus_item(select.cards[n], true)
		await wait(1.2)
		await shot("07_level_select_%02d" % (n + 1))
	SaveManager.set_setting("unlock_all", true)
	Game.goto_level_select()
	await wait(0.6)
	select = Game.screen as UiLevelSelect
	for n: int in [6, 9]:
		select._centre = true
		select.focus_item(select.cards[n], true)
		await wait(1.2)
		await shot("07_open_%02d" % (n + 1))
	SaveManager.set_setting("unlock_all", false)


## A shot with time standing still, so a short animation is caught where it is.
func freeze_shot(name_: String) -> void:
	Engine.time_scale = 0.0
	await shot(name_)
	Engine.time_scale = 1.0


func _cooks(brief: bool) -> void:
	get_viewport().disable_3d = true
	Game.goto_lobby()
	await wait(0.5)
	if not brief:
		await shot("lobby_0")
	PlayerManager.join(0)
	UiInput.last_device = 0
	await wait(2.6)
	if not brief:
		await shot("lobby_1")
	PlayerManager.set_duo(true)
	await wait(1.0)
	await shot("lobby_1_two_cooks")
	if not brief:
		var slot := PlayerManager.slots[0]
		for i in 6:
			PlayerManager.cycle_look(slot, 1)
		await wait(1.0)
		await shot("lobby_1_two_cooks_other")
		PlayerManager.join(-1)
		await wait(2.4)
		await shot("lobby_2")
	PlayerManager.clear()
	PlayerManager.join(0)
	PlayerManager.join(-1)
	PlayerManager.join(1)
	PlayerManager.join(2)
	PlayerManager.cycle_look(PlayerManager.slots[3], -1)
	PlayerManager.cycle_look(PlayerManager.slots[2], -1)
	await wait(2.6)
	await shot("lobby_4")
	Game.goto_menu()
	await wait(0.3)
	Game.screen.call("_open_howto")
	await wait(0.4)
	await shot("howto")
	(Game.screen.get_child(-1) as UiOverlay).back()


## The kitchen of a real session behind a HUD that reads a staged one, which has the combo and duo.
func _kitchen(level: String, two_cooks: bool) -> Array:
	var bots: Array[PlayerSlot] = [PlayerSlot.new(0, -2), PlayerSlot.new(1, -2)]
	var real := GameSession.create(level, bots, 3)
	add_child(real)
	var slot := PlayerSlot.new(0, 0)
	slot.partner = 1 if two_cooks else -1
	var fake := FakeSession.create(level, [slot] as Array[PlayerSlot]) as FakeSession
	var hud := UiHud.new()
	hud.setup(fake)
	add_child(hud)
	return [real, fake, hud]


func _close(kitchen: Array) -> void:
	for node: Node in kitchen:
		if node.get_parent() != null:
			remove_child(node)
		node.queue_free()
	await wait(0.2)


func _combo(brief: bool) -> void:
	get_viewport().disable_3d = true
	Game._clear()
	PlayerManager.clear()
	PlayerManager.join(0)
	var kitchen := _kitchen("ha_noi", false)
	var fake: FakeSession = kitchen[1]
	var hud: UiHud = kitchen[2]
	var dishes := ["bun_cha", "ca_phe_trung", "banh_cuon", "bun_cha_khong_rau", "ca_phe_sua"]
	for i in 5:
		fake.queue.add(dishes[i], 90, 85 - i * 16)
	fake.score.money = 64
	await wait(1.4)
	if not brief:
		await freeze_shot("hud_x1_5_tickets")
	for step in [1, 2, 3, 4]:
		fake.queue.serve(0, 40, 6 * step)
		fake.queue.add(dishes[step % 5])
		fake.score.money += 40 + 6 * step
		await wait(0.45)
		if step >= 2 and (not brief or step == 3):
			await freeze_shot("hud_x%d" % step)
		await wait(1.3)
	if not brief:
		await freeze_shot("hud_x4_settled")
		fake.queue.serve(1, 40, 6)
		await wait(0.12)
		await freeze_shot("hud_lost_shake")
		await wait(0.4)
		await freeze_shot("hud_lost_falling")
	await _close(kitchen)
	for level: String in ["pho_sang", "ha_noi"]:
		if brief and level == "ha_noi":
			break
		kitchen = _kitchen(level, true)
		fake = kitchen[1]
		fake.queue.add("pho_khong" if level == "pho_sang" else "bun_cha")
		fake.queue.add("pho_bo")
		fake.score.money = 1240
		await wait(1.2)
		if brief:
			fake.queue.serve(0, 40, 6)
			fake.queue.add("pho_bo")
			await wait(0.1)
			fake.queue.serve(0, 40, 12)
			await wait(0.4)
		await freeze_shot("hud_switch_" + level)
		await _close(kitchen)
	var results := UiResults.new()
	results.result = {"level_id": "ha_noi", "money": 412, "stars": 2, "thresholds": [200, 375, 600], "served": 12,
		"expired": 1, "tips": 96, "players": 1, "in_order": 9}
	add_child(results)
	await wait(0.4)
	results._finish_animation()
	await wait(0.4)
	await freeze_shot("results")
	results.queue_free()
	var loading := UiLoading.new()
	for id: String in LevelConfig.all_ids():
		if UiLoading.tip_key(id) == "TIP_6":
			loading.level_id = id
	if not loading.level_id.is_empty():
		add_child(loading)
		await wait(0.4)
		await shot("loading_tip6")
	loading.queue_free()


## A ball where the ogre's head will be, so that a banner lying over it is seen. A real boss brings its own.
func _stand_in(real: GameSession) -> void:
	if real.get("boss") != null:
		return
	var head := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 1.5
	ball.height = 3.0
	head.mesh = ball
	var skin := StandardMaterial3D.new()
	skin.albedo_color = UiOgre.SKIN
	head.material_override = skin
	head.position = real.level.boss_seat() + Vector3(0, 2.0, 0)
	real.add_child(head)


func _boss(all: bool) -> void:
	get_viewport().disable_3d = true
	for id: String in LevelConfig.all_ids():
		if not UiData.is_boss(id):
			SaveManager.record({"level_id": id, "stars": 2, "money": 300})
	Game._clear()
	PlayerManager.clear()
	for device in 4:
		PlayerManager.join(device)
	var bots: Array[PlayerSlot] = [PlayerSlot.new(0, -2), PlayerSlot.new(1, -2)]
	var real := GameSession.create("chan_tinh", bots, 3)
	add_child(real)
	real.process_mode = Node.PROCESS_MODE_DISABLED
	_stand_in(real)
	var fake := FakeSession.create("chan_tinh", PlayerManager.slots.duplicate()) as FakeSession
	var hud := UiHud.new()
	hud.setup(fake)
	add_child(hud)
	for id: String in ["pho_bo", "bun_cha", "com_tam", "pho_bo_khong_rau", "com_tam_suon_trung"]:
		fake.queue.add(id, 90, 70)
	fake.score.money = 182
	fake.event_warning.emit(&"slam")
	await wait(1.0)
	await freeze_shot("boss_course1")
	fake.feed(fake.boss.fight.starts[1])
	fake.event_changed.emit(&"slam", false)
	fake.event_changed.emit(&"course", true)
	fake.event_warning.emit(&"train")
	await wait(1.0)
	await freeze_shot("boss_course2")
	fake.event_changed.emit(&"course", false)
	fake.event_changed.emit(&"train", false)
	fake.feed(fake.boss.fight.starts[2] + 2)
	fake.event_changed.emit(&"fire", true)
	fake.event_changed.emit(&"angry", true)
	fake.event_warning.emit(&"breath")
	await wait(1.0)
	await freeze_shot("boss_course3")
	if all:
		for id: StringName in [&"fire", &"angry", &"breath"]:
			fake.event_changed.emit(id, false)
		fake.event_warning.emit(&"leak")
		fake.event_warning.emit(&"blackout")
		fake.feed(fake.boss.fight.need)
		fake.boss.fight.won = false  # the banners of a running fight with a full ogre
		await wait(1.0)
		await freeze_shot("boss_full")
	await _close([real, hud])
	if not all:
		return
	for stars: int in [2, 0]:
		var results := UiResults.new()
		if stars == 0:
			fake.feed(fake.boss.fight.need - 3)
		results.result = fake.result(stars)
		add_child(results)
		await wait(0.3)
		results._finish_animation()
		await wait(0.3)
		await freeze_shot("boss_results_won" if stars > 0 else "boss_results_lost")
		results.queue_free()
	fake.free()
	Game.goto_level_select()
	await wait(1.0)
	await shot("boss_map")
	SaveManager.record({"level_id": "sai_gon", "stars": 0, "money": 0})
	SaveManager.record({"level_id": "chan_tinh", "stars": 3, "money": 420})
	Game.goto_level_select()
	await wait(0.4)
	var select := Game.screen as UiLevelSelect
	select._centre = true
	select.focus_item(select.cards[-2], true)
	await wait(1.2)
	await shot("boss_map_beaten")
	Game._clear()
	var loading := UiLoading.new()
	loading.level_id = "chan_tinh"
	add_child(loading)
	await wait(0.4)
	await shot("boss_loading")
	loading.queue_free()
