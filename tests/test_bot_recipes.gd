extends "res://tests/sim.gd"
## A bot cooks and serves each recipe with real movement and buttons.


func _cook(level_id: String, recipe_id: String) -> void:
	var s: GameSession = make_session(level_id, 1, 3)
	var director: BotDirector = BotDirector.attach(s)
	director.only = recipe_id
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
