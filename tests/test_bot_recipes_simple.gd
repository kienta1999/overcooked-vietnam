extends "res://tests/sim.gd"
## A bot cooks and serves each simpler version with real movement and buttons.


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


func test_pho_khong() -> void:
	await _cook("pho_sang", "pho_khong")


func test_pho_bo_khong_rau() -> void:
	await _cook("pho_sang", "pho_bo_khong_rau")


func test_bun_bo_cha() -> void:
	await _cook("pho_den_long", "bun_bo_cha")


func test_banh_mi_pate() -> void:
	await _cook("xe_banh_mi", "banh_mi_pate")


func test_banh_mi_cha() -> void:
	await _cook("xe_banh_mi", "banh_mi_cha")


func test_goi_cuon_rau() -> void:
	await _cook("cho_dem", "goi_cuon_rau")


func test_ca_phe_den() -> void:
	await _cook("xe_banh_mi", "ca_phe_den")


func test_ca_phe_sua() -> void:
	await _cook("ha_noi", "ca_phe_sua")


func test_bun_cha_khong_rau() -> void:
	await _cook("ha_noi", "bun_cha_khong_rau")


func test_banh_cuon_khong_cha() -> void:
	await _cook("ha_noi", "banh_cuon_khong_cha")


func test_nem_lui_khong_rau() -> void:
	await _cook("hue", "nem_lui_khong_rau")


func test_mi_quang_khong_tom() -> void:
	await _cook("da_nang", "mi_quang_khong_tom")


func test_che_thach() -> void:
	await _cook("da_nang", "che_thach")


func test_com_ga_khong_rau() -> void:
	await _cook("hoi_an", "com_ga_khong_rau")


func test_banh_xeo_chay() -> void:
	await _cook("hoi_an", "banh_xeo_chay")


func test_com_tam_suon() -> void:
	await _cook("sai_gon", "com_tam_suon")


func test_com_tam_suon_trung() -> void:
	await _cook("sai_gon", "com_tam_suon_trung")


func test_hu_tieu_khong_tom() -> void:
	await _cook("sai_gon", "hu_tieu_khong_tom")
