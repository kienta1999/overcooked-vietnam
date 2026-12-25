extends "res://tests/sim.gd"
## A bot cooks and serves each recipe with real movement and buttons.


func _cook(level_id: String, recipe_id: String) -> void:
	var s: GameSession = make_session(level_id, 1, 3)
	var director: BotDirector = BotDirector.attach(s)
	# Order only this version, from the first second.
	s.level.weights = {recipe_id: 1}
	s.level.starts = {}
	s.queue.setup(s.level, 1, 3)
	var served: Array[String] = []
	s.queue.order_served.connect(func(o: Order, _p: int, _t: int) -> void: served.append(o.recipe_id))
	await run_until(s, func() -> bool: return served.has(recipe_id), 170.0)
	gut.p("%s served after %.1f s" % [recipe_id, s.tick_count / 60.0])
	assert_true(served.has(recipe_id), "bot served %s" % recipe_id)
	assert_gt(s.score.money, 0)
	director.detach()


func test_pho_bo() -> void:
	await _cook("pho_sang", "pho_bo")


func test_bun_bo() -> void:
	await _cook("pho_den_long", "bun_bo")


func test_banh_mi_thit() -> void:
	await _cook("xe_banh_mi", "banh_mi_thit")


func test_ca_phe_sua_da() -> void:
	await _cook("xe_banh_mi", "ca_phe_sua_da")


func test_goi_cuon_tom() -> void:
	await _cook("cho_dem", "goi_cuon_tom")


func test_bun_cha() -> void:
	await _cook("ha_noi", "bun_cha")


func test_banh_cuon() -> void:
	await _cook("ha_noi", "banh_cuon")


func test_ca_phe_trung() -> void:
	await _cook("ha_noi", "ca_phe_trung")


func test_nem_lui() -> void:
	await _cook("hue", "nem_lui")


func test_mi_quang() -> void:
	await _cook("da_nang", "mi_quang")


func test_che_sau_rieng() -> void:
	await _cook("da_nang", "che_sau_rieng")


func test_com_ga() -> void:
	await _cook("hoi_an", "com_ga")


func test_banh_xeo() -> void:
	await _cook("hoi_an", "banh_xeo")


func test_com_tam() -> void:
	await _cook("sai_gon", "com_tam")


func test_hu_tieu() -> void:
	await _cook("sai_gon", "hu_tieu")
