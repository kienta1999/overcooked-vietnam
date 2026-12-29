extends "res://tests/sim.gd"
## The boss level: the pure rules first, then the kitchen.

const DT: float = 1.0 / 60.0


func _cfg() -> Dictionary:
	return LevelConfig.load_level("chan_tinh").boss.duplicate(true)


func _fight(players: int, cfg: Dictionary = {}) -> BossFight:
	var f := BossFight.new()
	f.setup(_cfg() if cfg.is_empty() else cfg, players)
	return f


func _queue(f: BossFight) -> OrderQueue:
	var q := OrderQueue.new()
	q.setup(LevelConfig.load_level("chan_tinh"), 2, 5)
	q.set_boss(f)
	q.order_served.connect(func(_o: Order, _p: int, _t: int) -> void: f.feed())
	return q


func _wait_queue(q: OrderQueue, seconds: float) -> void:
	for i: int in roundi(seconds / DT):
		q.tick(DT)


func _run(f: BossFight, seconds: float, time_left: float = 100.0) -> void:
	for i: int in roundi(seconds / DT):
		f.tick(DT, time_left)


## [second, attack] of every warning while the fight runs on its own.
func _timeline(f: BossFight, seconds: float, time_left: float = 100.0) -> Array:
	var out: Array = []
	var clock: Array[int] = [0]
	var note := func(a: StringName) -> void: out.append([clock[0] * DT, a])
	f.warned.connect(note)
	for i: int in roundi(seconds / DT):
		clock[0] += 1
		f.tick(DT, time_left)
	f.warned.disconnect(note)
	return out


func test_courses_share_the_dishes() -> void:
	for p: int in range(1, 5):
		var f: BossFight = _fight(p)
		assert_eq(f.starts[0], 0)
		assert_eq(f.starts[1], roundi(f.need * 0.3))
		assert_eq(f.starts[2], roundi(f.need * 0.65))
		assert_eq(f.course_of(f.starts[1] - 1), 0)
		assert_eq(f.course_of(f.starts[1]), 1)
		assert_eq(f.course_of(f.need - 1), 2)


func test_tickets_come_one_a_second_and_follow_the_courses() -> void:
	var f: BossFight = _fight(3)
	var q: OrderQueue = _queue(f)
	_wait_queue(q, 0.9)
	assert_eq(q.orders.size(), 0)
	_wait_queue(q, 0.2)
	assert_eq(q.orders.size(), 1)
	_wait_queue(q, 5.0)
	assert_eq(q.orders.size(), f.open)
	var issued: int = f.open
	for o: Order in q.orders:
		assert_has(f.dishes_of(0), o.recipe_id)
	while not f.won:
		var o: Order = q.orders[0]
		q.try_serve(o.recipe_id)
		assert_lte(f.fed + q.orders.size(), f.need, "never more tickets than dishes left")
		if f.won:
			break
		_wait_queue(q, 1.05)
		assert_eq(q.orders.size(), mini(f.open, f.need - f.fed), "a new one a second after one left")
		for fresh: Order in q.orders:
			if fresh.uid > issued:
				issued = fresh.uid
				assert_eq(fresh.course, f.course_of(fresh.uid - 1), "ticket %d" % fresh.uid)
				assert_has(f.dishes_of(fresh.course), fresh.recipe_id)
	assert_eq(f.fed, f.need)
	assert_eq(issued, f.need, "exactly as many tickets as dishes")


func test_an_expired_order_is_replaced_in_the_same_course() -> void:
	var f: BossFight = _fight(2)
	var q: OrderQueue = _queue(f)
	_wait_queue(q, 3.5)
	var first: Order = q.orders[0]
	q.try_serve(q.orders[1].recipe_id if q.orders[1].recipe_id != first.recipe_id else first.recipe_id)
	_wait_queue(q, 1.1)
	var old: Order = q.orders[0]
	old.time_left = 0.01
	var last_uid: int = q.orders.back().uid
	_wait_queue(q, 0.1)
	assert_eq(f.fed, 1, "an expired dish does not count")
	_wait_queue(q, 1.1)
	assert_eq(q.orders.size(), f.open)
	assert_eq(q.orders.back().uid, last_uid + 1)
	assert_eq(q.orders.back().course, old.course)


func test_win_at_the_last_dish_and_stars_at_the_seconds() -> void:
	var cfg: Dictionary = _cfg()
	cfg.star_left[0] = [0, 25, 55]
	var f: BossFight = _fight(1, cfg)
	for i: int in f.need - 1:
		f.feed()
	assert_false(f.won)
	assert_eq(f.stars(100.0), 0, "not won yet")
	f.feed()
	assert_true(f.won)
	for pair: Array in [[0.0, 1], [24.9, 1], [25.0, 2], [54.9, 2], [55.0, 3]]:
		assert_eq(f.stars(pair[0]), pair[1], "%s s left" % pair[0])


func test_attacks_come_in_order_and_at_their_time() -> void:
	var f: BossFight = _fight(2)
	var seen: Array = _timeline(f, 140.0)
	var cfg: Dictionary = _cfg()
	var names: Array = seen.map(func(e: Array) -> String: return String(e[1]))
	var expected: Array = cfg.courses[0].attacks
	for i: int in names.size():
		assert_eq(names[i], expected[i % expected.size()])
	assert_almost_eq(float(seen[0][0]), float(cfg.first_attack), 0.1)
	# The next one a gap after the last was over.
	var gap: float = float(cfg.courses[0].gap)
	var slam: float = f.warnings[&"slam"] + f.lasts[&"slam"]
	assert_almost_eq(float(seen[1][0]) - float(seen[0][0]), slam + gap, 0.1)


func test_one_player_waits_longer() -> void:
	var cfg: Dictionary = _cfg()
	var one: BossFight = _fight(1)
	var two: BossFight = _fight(2)
	assert_almost_eq(one.gap(), two.gap() * float(cfg.solo_gap), 0.001)


func test_an_expired_order_brings_the_breath() -> void:
	var f: BossFight = _fight(2)
	_run(f, 3.0)
	f.expired(0)
	f.expired(0)
	var seen: Array = _timeline(f, 3.0)
	assert_eq(seen.size(), 1, "only one breath is waiting")
	assert_eq(seen[0][1], &"breath")
	assert_almost_eq(float(seen[0][0]), BossFight.ANGER_DELAY, 0.05)


func test_anger_waits_for_the_attack_that_runs() -> void:
	var cfg: Dictionary = _cfg()
	cfg.first_attack = 0.0
	var f: BossFight = _fight(2, cfg)
	_run(f, 0.1)
	assert_eq(f.attack, &"slam")
	f.expired(0)
	var seen: Array = _timeline(f, 4.0)
	assert_eq(seen.size(), 1)
	assert_eq(seen[0][1], &"breath")
	assert_almost_eq(float(seen[0][0]), f.warnings[&"slam"] + f.lasts[&"slam"], 0.2)


func test_a_new_course_is_quiet_for_a_while() -> void:
	var cfg: Dictionary = _cfg()
	cfg.first_attack = 1.0
	var f: BossFight = _fight(2, cfg)
	watch_signals(f)
	for i: int in f.starts[1]:
		f.feed()
	assert_signal_emit_count(f, "course_changed", 1)
	assert_eq(f.course, 1)
	var seen: Array = _timeline(f, 6.0)
	assert_eq(seen.size(), 1)
	assert_almost_eq(float(seen[0][0]), BossFight.CALM, 0.05)
	assert_eq(String(seen[0][1]), String(cfg.courses[1].attacks[0]), "the list of the new course starts over")


func test_no_warning_near_the_end_and_no_breath_in_a_burning_kitchen() -> void:
	var cfg: Dictionary = _cfg()
	cfg.first_attack = 0.0
	var f: BossFight = _fight(2, cfg)
	assert_eq(_timeline(f, 2.0, BossFight.QUIET_END - 0.1), [])
	cfg.courses[0].attacks = ["breath", "slam"]
	f = _fight(2, cfg)
	f.burning = BossFight.BREATH_LIMIT
	var seen: Array = _timeline(f, 1.0)
	assert_eq(String(seen[0][1]), "slam", "the breath is skipped")


func test_nothing_happens_after_the_win() -> void:
	var f: BossFight = _fight(1)
	for i: int in f.need:
		f.feed()
	assert_eq(_timeline(f, 60.0), [])


func test_the_validator_checks_the_boss() -> void:
	var level: LevelConfig = LevelConfig.load_level("chan_tinh")
	level.boss = level.boss.duplicate(true)
	assert_eq(LevelValidator.validate(level), [] as Array[String])
	level.boss.courses[0].share = 0.5
	level.boss.courses[1].attacks = ["quake"]
	level.boss.need = [1]
	level.boss.courses[2].dishes = {"bun_bo": 1}
	var errors: String = str(LevelValidator.validate(level))
	for word: String in ["shares", "quake", "four entries", "bun_bo"]:
		assert_string_contains(errors, word)


func test_other_levels_have_no_boss() -> void:
	for id: String in LevelConfig.all_ids():
		assert_eq(LevelConfig.load_level(id).boss.is_empty(), id != "chan_tinh", id)
	var s: GameSession = make_session("ha_noi", 2)
	assert_null(s.boss)
	assert_false(s.result().has("boss"))


# The kitchen. The session is stepped by hand so that every tick is known.


func _kitchen(players: int, duo: bool = false) -> GameSession:
	var slots: Array[PlayerSlot] = bot_slots(players)
	if duo:
		slots[0].partner = 1
	var s: GameSession = GameSession.create("chan_tinh", slots, 3)
	add_child_autofree(s)
	s.set_physics_process(false)
	# Never change the lists of the level file itself.
	s.boss.fight._courses = s.boss.fight._courses.duplicate(true)
	_steps(s, GameSession.COUNTDOWN_TIME + 0.1)
	return s


func _steps(s: GameSession, seconds: float) -> void:
	for i: int in roundi(seconds / DT):
		s.step(DT)


## The boss warns this attack now.
func _force(s: GameSession, attack: String) -> void:
	for course: Dictionary in s.boss.fight._courses:
		course.attacks = [attack]
	s.boss.fight._wait = 0.0
	s.step(DT)


func _place(s: GameSession, p: Player, col: int, row: int) -> void:
	p.position = s.level.tile_position(col, row)


func _station(s: GameSession, code: String) -> Station:
	for st: Station in s.stations:
		if st.code == code:
			return st
	return null


func test_slam_hits_inside_the_ring_and_not_outside() -> void:
	var s: GameSession = _kitchen(4)
	s.boss.fight._courses[0].slams = 1
	for i: int in 4:
		_place(s, s.players[i], 1 + i * 4, 3)
	_force(s, "slam")
	assert_eq(s.boss.marks.size(), 1)
	var at: Vector3 = s.boss.marks[0].at
	var inside: Array[Player] = s.players.filter(func(p: Player) -> bool: return s.boss.danger(p.position))
	assert_eq(inside.size(), 1)
	var near: LooseItem = s.drop(ItemState.from_key("hanh:whole:raw"), at + Vector3(0.5, 0, 0))
	var far: LooseItem = s.drop(ItemState.from_key("hanh:whole:raw"), at + Vector3(1.6, 0, 0))
	_steps(s, 2.1)
	for p: Player in s.players:
		assert_eq(p.hits, 1 if p in inside else 0)
	assert_false(s.loose.has(near))
	assert_true(s.loose.has(far))
	_steps(s, 1.0)
	var victim: Player = inside[0]
	assert_gt(Vector2(victim.position.x - at.x, victim.position.z - at.z).length(), BossFight.SLAM_RADIUS)
	assert_true(LevelValidator.is_floor(s.level.layout[s.tile_at(victim.position).y][s.tile_at(victim.position).x]))


func test_slam_sends_the_vessel_back_dirty_and_the_extinguisher_home() -> void:
	var s: GameSession = _kitchen(2)
	s.boss.fight._courses[0].slams = 2
	_place(s, s.players[0], 2, 3)
	_place(s, s.players[1], 12, 3)
	s.players[0].set_held(DishState.new("bowl"))
	s.stock["bowl"] -= 1
	s.fires.stand.take(s.players[1])
	var bowls: int = count_vessels(s, "bowl")
	_force(s, "slam")
	assert_eq(s.boss.marks.size(), 2)
	_steps(s, 2.1)
	assert_null(s.players[0].held)
	assert_eq(s.returning.size(), 1)
	assert_eq(count_vessels(s, "bowl"), bowls, "no bowl lost")
	assert_eq(s.fires.stand.held, s.fires.extinguisher)


func test_one_person_with_two_cooks_is_one_player() -> void:
	var s: GameSession = _kitchen(1, true)
	assert_eq(s.boss.fight.need, int(s.level.boss.need[0]))
	s.boss.fight._courses[0].slams = 3
	_place(s, s.players[0], 2, 3)
	_place(s, s.players[1], 12, 3)
	_force(s, "slam")
	assert_eq(s.boss.marks.size(), 1)
	assert_eq(s.boss.marks[0].at, s.level.tile_position(2, 3), "the cook being played")


func test_slam_on_the_lane() -> void:
	var s: GameSession = _kitchen(1)
	_place(s, s.players[0], 5, 3)
	_force(s, "slam")
	_steps(s, 3.0)
	assert_eq(s.players[0].hits, 1)
	assert_false(s.boss.danger(s.players[0].position))
	assert_almost_eq(s.players[0].position.y, 0.0, 0.001)


func test_breath_lights_stations() -> void:
	var s: GameSession = _kitchen(2)
	_force(s, "breath")
	assert_eq(s.fires.count(), 0, "warned first")
	_steps(s, 2.6)
	assert_eq(s.fires.count(), 1)
	assert_eq(s.fires.lit, 1)


func test_breath_takes_two_in_the_last_course() -> void:
	var s: GameSession = _kitchen(2)
	s.boss.fight.course = 2
	_force(s, "breath")
	_steps(s, 2.6)
	var burning: Array[Station] = s.fires.stations()
	assert_eq(burning.size(), 2)
	assert_gt(maxi(absi(burning[0].tile.x - burning[1].tile.x), absi(burning[0].tile.y - burning[1].tile.y)), 1)


func test_breath_spares_a_heater_with_food() -> void:
	var s: GameSession = _kitchen(2)
	for st: Station in s.stations:
		if st is HeaterStation:
			st.set_held(ItemState.from_key("banh_pho:whole:raw"))
	for i: int in 30:
		s.boss._aim_breath(1.0)
	for b: Dictionary in s.boss._breaths:
		assert_false(b.station is HeaterStation)


func test_leak_blackout_and_lane_passes_are_called() -> void:
	var s: GameSession = _kitchen(2)
	watch_signals(s)
	_force(s, "leak")
	_steps(s, 2.1)
	assert_true(s.leak)
	assert_signal_emitted_with_parameters(s, "event_warning", [&"leak"])
	_steps(s, 14.1)
	assert_false(s.leak)
	_force(s, "blackout")
	_steps(s, 2.1)
	assert_true(s.blackout)
	_steps(s, 8.1)
	assert_false(s.blackout)
	_force(s, "train")
	assert_true(s.hazards.closed())
	_steps(s, 3.2)
	assert_eq(s.hazards.lane.state, &"active")
	assert_eq(s.hazards.lane.count, 1)
	_steps(s, 3.0)
	assert_false(s.hazards.closed())
	_force(s, "scooter")
	_steps(s, 2.8)
	var at: Array[float] = s.hazards.lane.positions()
	assert_eq(at.size(), 2)
	assert_eq(at[0], at[1], "side by side")


func test_the_end_is_at_once_and_finished_comes_later_exactly_once() -> void:
	var s: GameSession = _kitchen(1)
	var got: Array[Dictionary] = []
	s.finished.connect(func(r: Dictionary) -> void: got.append(r))
	_place(s, s.players[0], 2, 3)
	_force(s, "slam")
	s.boss.fight.fed = s.boss.fight.need - 1
	s.queue.orders.append(Order.new("pho_khong", 50.0, 99))
	s.queue.try_serve("pho_khong")
	var left: float = s.time_left
	_steps(s, DT)
	assert_eq(s.phase, GameSession.Phase.DONE)
	assert_eq(got.size(), 0)
	assert_eq(s.boss.marks.size(), 0)
	_steps(s, 2.4)
	assert_eq(got.size(), 0)
	_steps(s, 0.2)
	assert_eq(got.size(), 1)
	_steps(s, 5.0)
	assert_eq(got.size(), 1)
	assert_eq(s.time_left, left, "the clock stops")
	assert_eq(s.players[0].hits, 0, "nothing hurts any more")
	var r: Dictionary = got[0]
	assert_true(r.boss.won)
	assert_eq(r.stars, 3)
	assert_eq(r.boss.fed, r.boss.need)
	assert_eq(r.thresholds, r.boss.star_left)
	assert_almost_eq(float(r.boss.left), left, 0.001)


func test_time_over_is_a_loss() -> void:
	var s: GameSession = _kitchen(2)
	var got: Array[Dictionary] = []
	s.finished.connect(func(r: Dictionary) -> void: got.append(r))
	s.time_left = 0.05
	_steps(s, 3.0)
	assert_eq(got.size(), 1)
	assert_false(got[0].boss.won)
	assert_eq(got[0].stars, 0)


func test_the_slam_gets_faster_with_each_course() -> void:
	var f := BossFight.new()
	f.setup(LevelConfig.load_level("chan_tinh").boss, 2)
	var seen: Array[float] = [f.warnings[&"slam"]]
	f.course_changed.connect(func(_c: int) -> void: seen.append(f.warnings[&"slam"]))
	while not f.won:
		f.feed()
	assert_eq(seen, [2.0, 1.7, 1.4] as Array[float])
