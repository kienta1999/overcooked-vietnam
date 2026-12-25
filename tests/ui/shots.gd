extends Node
## Screenshot tour of every screen:
## gd_render --resolution 1920x1080 res://tests/ui/shots.tscn -- <out_dir> [lang] [menus|play|hud]
## Software rendering is slow: "menus" and "play" are each half of the tour, "hud" is "play" without the staged tickets.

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
