extends GutTest
## Pure rules: recipes, cooking, orders, money and stars.

var book: RecipeBook = RecipeBook.load_default()


func _permutations(list: Array) -> Array:
	if list.size() <= 1:
		return [list.duplicate()]
	var out: Array = []
	for i: int in list.size():
		var rest: Array = list.duplicate()
		var head: Variant = rest.pop_at(i)
		for p: Array in _permutations(rest):
			p.push_front(head)
			out.append(p)
	return out


func test_every_recipe_builds_in_any_order() -> void:
	assert_eq(book.recipes.size(), 36, "33 dish versions and three rolls")
	for id: String in book.recipes:
		var vessel: String = book.vessel_of(id)
		for order: Array in _permutations(book.parts_of(id)):
			var parts: Array[String] = []
			var ok: bool = true
			for part: String in order:
				ok = ok and book.can_add(vessel, parts, part)
				parts.append(part)
			if not ok or book.match_recipe(vessel, parts) != id:
				fail_test("%s fails for order %s" % [id, order])
				return
		pass_test(id)


func test_bad_parts_are_refused() -> void:
	var empty: Array[String] = []
	var bowl: Array[String] = ["banh_pho:whole:cooked"]
	var broth: Array[String] = ["nuoc_pho"]
	assert_false(book.can_add("bowl", empty, "banh_pho:whole:burnt"), "burnt")
	assert_false(book.can_add("bowl", empty, "banh_pho:whole:raw"), "not cooked")
	assert_false(book.can_add("bowl", empty, "thit_bo:whole:raw"), "not chopped")
	assert_false(book.can_add("bowl", bowl, "banh_pho:whole:cooked"), "duplicate")
	assert_false(book.can_add("bowl", bowl, "nuoc_hue"), "wrong broth")
	assert_false(book.can_add("bowl", broth, "gio_heo:whole:cooked"), "bun bo meat in pho")
	assert_false(book.can_add("plate", empty, "nuoc_pho"), "wrong vessel")
	assert_eq(book.match_recipe("bowl", bowl), "", "incomplete")


func test_no_two_recipes_are_the_same() -> void:
	var seen: Dictionary = {}
	for id: String in book.recipes:
		var parts: Array[String] = book.parts_of(id)
		parts.sort()
		var key: String = "%s|%s" % [book.vessel_of(id), ",".join(parts)]
		assert_false(seen.has(key), "%s equals %s" % [id, seen.get(key)])
		seen[key] = id


func test_only_the_exact_set_matches() -> void:
	var parts: Array[String] = ["banh_pho:whole:cooked", "nuoc_pho"]
	assert_eq(book.match_recipe("bowl", parts), "pho_khong")
	assert_true(book.can_add("bowl", parts, "thit_bo:chopped:raw"), "a finished dish can grow")
	parts.append("thit_bo:chopped:raw")
	assert_eq(book.match_recipe("bowl", parts), "pho_bo_khong_rau")
	parts.append("hanh:chopped:raw")
	assert_eq(book.match_recipe("bowl", parts), "pho_bo")


func test_only_useful_states() -> void:
	for key: String in ["trung:chopped:raw", "trung:whole:cooked", "trung:whole:raw",
			"ga:whole:cooked", "ga:chopped:raw", "ga:chopped:cooked", "banh_pho:whole:raw"]:
		assert_true(book.is_useful(key), key)
	for key: String in ["trung:chopped:cooked", "trung:whole:burnt", "banh_pho:chopped:raw",
			"sau_rieng:chopped:cooked", "nem_lui:chopped:raw"]:
		assert_false(book.is_useful(key), key)


func test_item_keys() -> void:
	var item := ItemState.new(&"thit_bo")
	assert_eq(item.key(), "thit_bo:whole:raw")
	item.chopped = true
	assert_eq(item.key(), "thit_bo:chopped:raw")
	assert_eq(ItemState.from_key("banh_mi:whole:cooked").heat, ItemState.Heat.COOKED)
	assert_eq(ItemState.new(&"goi_cuon").key(), "goi_cuon")


func test_cook_then_burn_on_time() -> void:
	for pair: Array in [["boil", &"banh_pho"], ["grill", &"banh_mi"], ["fry", &"thit_bam"], ["steam", &"bot_gao"]]:
		var kind: String = pair[0]
		var item := ItemState.new(pair[1])
		var timer: CookTimer = CookTimer.for_kind(item, kind)
		var cook: int = int(GameData.num(kind + "_time"))
		var burn: int = int(GameData.num(kind + "_burn"))
		var warn: int = int(GameData.num(kind + "_warn"))
		watch_signals(timer)
		for i: int in cook * 60 - 1:
			timer.tick(1.0 / 60.0)
		assert_eq(item.heat, ItemState.Heat.RAW, kind)
		timer.tick(1.0 / 60.0)
		assert_eq(item.heat, ItemState.Heat.COOKED, kind)
		assert_false(timer.is_warning())
		for i: int in (burn - warn) * 60:
			timer.tick(1.0 / 60.0)
		assert_true(timer.is_warning(), "warns for the last %d s" % warn)
		for i: int in warn * 60 - 1:
			timer.tick(1.0 / 60.0)
		assert_eq(item.heat, ItemState.Heat.COOKED, "saved if lifted now")
		timer.tick(1.0 / 60.0)
		assert_eq(item.heat, ItemState.Heat.BURNT, kind)
		assert_signal_emit_count(timer, "cooked", 1)
		assert_signal_emit_count(timer, "burnt", 1)


func _queue(level_id: String, players: int, rng_seed: int) -> OrderQueue:
	var q := OrderQueue.new()
	q.setup(LevelConfig.load_level(level_id), players, rng_seed)
	return q


func _sequence(q: OrderQueue, seconds: float) -> Array[String]:
	var out: Array[String] = []
	q.order_added.connect(func(o: Order) -> void: out.append(o.recipe_id))
	for i: int in int(seconds * 10):
		q.tick(0.1)
	return out


func test_same_seed_same_orders() -> void:
	var a: Array[String] = _sequence(_queue("mua_mua", 2, 42), 600)
	var b: Array[String] = _sequence(_queue("mua_mua", 2, 42), 600)
	var c: Array[String] = _sequence(_queue("mua_mua", 2, 43), 600)
	assert_gt(a.size(), 10)
	assert_eq(a, b)
	assert_ne(a, c)


func test_never_three_equal_in_a_row() -> void:
	for s: int in range(1, 21):
		var seq: Array[String] = _sequence(_queue("xe_banh_mi", 4, s), 900)
		for i: int in range(2, seq.size()):
			if seq[i] == seq[i - 1] and seq[i] == seq[i - 2]:
				fail_test("seed %d repeats %s three times" % [s, seq[i]])
				return
	pass_test("no triples")


func test_first_order_refill_and_cap() -> void:
	var q: OrderQueue = _queue("pho_sang", 2, 1)
	for i: int in 119:
		q.tick(1.0 / 60.0)
	assert_eq(q.orders.size(), 0, "nothing before second 2")
	q.tick(1.0 / 60.0)
	assert_eq(q.orders.size(), 1)
	assert_true(q.try_serve("pho_khong"))
	for i: int in 59:
		q.tick(1.0 / 60.0)
	assert_eq(q.orders.size(), 0)
	q.tick(1.0 / 60.0)
	assert_eq(q.orders.size(), 1, "refilled 1 s after the queue emptied")
	var full: OrderQueue = _queue("xe_banh_mi", 4, 1)
	var peak: int = 0
	for i: int in 3000:
		full.tick(0.05)
		peak = maxi(peak, full.orders.size())
	assert_eq(peak, 5)


func test_player_count_scaling() -> void:
	var level: LevelConfig = LevelConfig.load_level("pho_sang")
	assert_almost_eq(OrderQueue.interval_for(level, 1), 35.2, 0.001)
	assert_almost_eq(OrderQueue.interval_for(level, 2), 22.0, 0.001)
	assert_almost_eq(OrderQueue.interval_for(level, 3), 17.6, 0.001)
	assert_almost_eq(OrderQueue.interval_for(level, 4), 14.3, 0.001)
	for players: int in [1, 2]:
		var q: OrderQueue = _queue("pho_sang", players, 1)
		for i: int in 21:
			q.tick(0.1)
		assert_almost_eq(q.orders[0].time_total, 91.0 if players == 1 else 70.0, 0.001)


func test_expiry_penalty_and_no_negative_money() -> void:
	var q: OrderQueue = _queue("pho_sang", 2, 1)
	var score := ScoreKeeper.new()
	score.setup(LevelConfig.load_level("pho_sang"), 2)
	q.order_expired.connect(func(o: Order) -> void: score.add_expired(q.book.price(o.recipe_id)))
	score.money = 60
	watch_signals(q)
	for i: int in 730:
		q.tick(0.1)
	assert_signal_emit_count(q, "order_expired", 1)
	assert_eq(score.money, 45, "half of 30 taken")
	score.add_expired(55)
	score.add_expired(55)
	assert_eq(score.money, 0)
	assert_eq(score.expired_count, 3)


func test_serving_pays_the_most_urgent() -> void:
	var q: OrderQueue = _queue("pho_sang", 2, 1)
	for i: int in 250:
		q.tick(0.1)
	assert_eq(q.orders.size(), 2)
	var older: int = q.orders[0].uid
	q.orders.reverse()
	var paid: Array[int] = []
	q.order_served.connect(func(o: Order, _p: int, _t: int) -> void: paid.append(o.uid))
	assert_true(q.try_serve("pho_khong"))
	assert_eq(paid, [older] as Array[int])
	assert_false(q.try_serve("bun_bo"), "not ordered")


func test_tip_boundaries() -> void:
	assert_eq(OrderQueue.tip_for(50, 1.0), 15)
	assert_eq(OrderQueue.tip_for(50, 0.6601), 15)
	assert_eq(OrderQueue.tip_for(50, 0.66), 7, "exactly 66% is the low tip")
	assert_eq(OrderQueue.tip_for(50, 0.3301), 7)
	assert_eq(OrderQueue.tip_for(50, 0.33), 0, "exactly 33% is no tip")
	assert_eq(OrderQueue.tip_for(55, 0.9), 16, "rounded down")


func test_star_table_for_two_players() -> void:
	# Par by hand: one order per interval, worth the weighted price of what has joined by then.
	var table: Dictionary = {
		"pho_sang": [85, 150, 235],
		"xe_banh_mi": [70, 125, 195],
		"cho_dem": [125, 220, 345],
		"pho_den_long": [130, 225, 355],
		"mua_mua": [135, 235, 370],
		"ha_noi": [130, 225, 355],
		"hue": [135, 235, 370],
		"da_nang": [130, 225, 355],
		"hoi_an": [135, 240, 375],
		"sai_gon": [150, 265, 415],
	}
	assert_eq(LevelConfig.all_ids().size(), 10)
	for id: String in LevelConfig.all_ids():
		var expected: Array[int] = []
		expected.assign(table[id])
		assert_eq(ScoreKeeper.star_thresholds(LevelConfig.load_level(id), 2), expected, id)


func test_star_thresholds_for_other_player_counts() -> void:
	# Three stars in Hanoi would be 190 and 545 without the correction.
	var level: LevelConfig = LevelConfig.load_level("ha_noi")
	var solo: Array[int] = ScoreKeeper.star_thresholds(level, 1)
	var four: Array[int] = ScoreKeeper.star_thresholds(level, 4)
	gut.p("%s %s" % [solo, four])
	assert_almost_eq(solo[2], int(190 * 1.4), 5)
	assert_almost_eq(four[2], int(545 * 0.9), 5)
	for t: Array[int] in [solo, four]:
		assert_true(t[0] < t[1] and t[1] < t[2])


func test_fuller_dishes_join_later() -> void:
	# Nothing served yet: only the dishes that are open from the start, however late it is.
	for id: String in _sequence(_queue("pho_sang", 2, 5), 600):
		assert_eq(id, "pho_khong")
	var q: OrderQueue = _queue("pho_sang", 2, 5)
	var at: Dictionary = {}
	var clock: Array[float] = [0.0]
	q.order_added.connect(func(o: Order) -> void:
		if not at.has(o.recipe_id):
			at[o.recipe_id] = clock[0])
	for i: int in 6000:
		clock[0] = (i + 1) * 0.1
		q.tick(0.1)
		if not q.orders.is_empty():
			q.try_serve(q.orders[0].recipe_id)
	assert_eq(at.size(), 3, "every version is ordered in the end")
	assert_gte(float(at.pho_bo_khong_rau), 45.0 - 0.001)
	assert_gte(float(at.pho_bo), 90.0 - 0.001)


func test_stars() -> void:
	var score := ScoreKeeper.new()
	score.setup(LevelConfig.load_level("pho_sang"), 2)
	for pair: Array in [[0, 0], [84, 0], [85, 1], [150, 2], [234, 2], [235, 3]]:
		score.money = pair[0]
		assert_eq(score.stars(), pair[1], "money %d" % pair[0])
