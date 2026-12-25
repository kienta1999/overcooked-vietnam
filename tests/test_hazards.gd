extends "res://tests/sim.gd"
## The train, the scooters and the boats.

const TRAIN: Dictionary = {"id": "train", "first": 25, "every": 35, "warning": 3.0, "speed": 14, "length": 8}
const SCOOTER: Dictionary = {"id": "scooter", "first": 15, "every": 11, "warning": 1.5, "speed": 9, "length": 1.8}


func _lane(cfg: Dictionary, players: int = 2, total: float = 240.0) -> LaneHazard:
	var lane := LaneHazard.new()
	lane.setup(cfg, 8.0, players, total)
	return lane


func _run(lane: LaneHazard, until: float) -> void:
	while lane.elapsed < until - 0.001:
		lane.tick(1.0 / 60.0)


func test_lane_timing() -> void:
	var lane: LaneHazard = _lane(TRAIN)
	watch_signals(lane)
	_run(lane, 21.9)
	assert_eq(lane.state, &"idle")
	_run(lane, 22.1)
	assert_eq(lane.state, &"warning")
	assert_eq(lane.positions(), [] as Array[float])
	_run(lane, 25.1)
	assert_eq(lane.state, &"active")
	# 8 lane + 8 train + 10 m off the map on both sides, at 14 m/s.
	_run(lane, 27.7)
	assert_eq(lane.state, &"idle")
	assert_signal_emit_count(lane, "warned", 1)
	assert_signal_emit_count(lane, "started", 1)
	assert_signal_emit_count(lane, "finished", 1)
	_run(lane, 57.1)
	assert_eq(lane.state, &"warning", "again 35 s later")


func test_danger_zone_moves_along_the_lane() -> void:
	var lane: LaneHazard = _lane(TRAIN)
	_run(lane, 24.9)
	assert_false(lane.danger(0.0, 0.35), "not before it starts")
	_run(lane, 25.0 + 0.5)
	# Front at -10 + 7 = -3.
	assert_false(lane.danger(0.0, 0.35))
	_run(lane, 25.0 + 1.0)
	# Front at 4, tail at -4.
	assert_true(lane.danger(0.5))
	assert_true(lane.danger(3.8))
	assert_false(lane.danger(5.0, 0.35))


func test_scooters_alternate_and_pair_up_at_the_end() -> void:
	var lane: LaneHazard = _lane(SCOOTER)
	var directions: Array[int] = []
	var counts: Array[int] = []
	var at: Array[float] = []
	lane.warned.connect(func() -> void:
		directions.append(lane.direction)
		counts.append(lane.count)
		at.append(lane.elapsed + 1.5))
	_run(lane, 240.0)
	assert_eq(directions.slice(0, 4), [1, -1, 1, -1] as Array[int])
	for i: int in counts.size():
		assert_eq(counts[i], 2 if at[i] >= 180.0 - 0.1 and i % 3 == 2 else 1, "pass %d" % i)
	assert_has(counts, 2)


func test_one_player_gets_fewer_passes() -> void:
	assert_almost_eq(_lane(TRAIN, 1).every, 52.5, 0.001)
	assert_almost_eq(_lane(TRAIN, 2).every, 35.0, 0.001)
	assert_almost_eq(_lane(SCOOTER, 1).every, 16.5, 0.001)


func _playing(level_id: String, players: int) -> GameSession:
	var s: GameSession = make_session(level_id, players)
	await run_until(s, func() -> bool: return s.phase == GameSession.Phase.PLAYING, 5.0)
	return s


func _place(p: Player, at: Vector3) -> void:
	p.position = at
	p.reset_physics_interpolation()


func _until_active(s: GameSession) -> void:
	await run_until(s, func() -> bool: return s.hazards.lane.state == &"active", 40.0)


func test_being_hit() -> void:
	var s: GameSession = await _playing("ha_noi", 2)
	var p: Player = s.players[0]
	var other: Player = s.players[1]
	assert_true(s.take_vessel("plate"))
	p.set_held(DishState.new("plate"))
	await run_until(s, func() -> bool: return s.hazards.lane.state == &"warning", 40.0)
	_place(p, s.level.tile_position(6, 3))
	var off: Vector3 = other.position
	var money: int = s.score.money
	watch_signals(s)
	await run_until(s, func() -> bool: return p.hits > 0, 6.0)
	assert_eq(p.hits, 1)
	assert_null(p.held)
	assert_eq(s.returning.size(), 1, "the plate is on its way back")
	assert_eq(count_vessels(s, "plate"), int(s.level.dishes.plate))
	assert_eq(other.hits, 0)
	assert_almost_eq(other.position.x, off.x, 0.01)
	assert_eq(s.score.money, money)
	var from: Vector3 = p.position
	p.input.move = Vector2(1, 0)
	p.input.press_grab()
	await run_until(s, func() -> bool: return false, 0.5)
	assert_gt(p.stun_left, 0.0)
	assert_false(s.hazards.on_lane(p.position), "thrown off the lane")
	assert_eq(s.tile_at(p.position), Vector2i(4, 3), "sideways, over the counter onto floor")
	assert_ne(from, p.position)
	await run_until(s, func() -> bool: return p.stun_left <= 0.0, 2.0)
	assert_eq(p.stun_left, 0.0, "the stun ends")
	assert_false(p.can_be_hit(), "a moment of grace")
	await run_until(s, func() -> bool: return p.can_be_hit(), 2.0)
	assert_true(p.can_be_hit())


func test_no_second_hit_during_grace() -> void:
	var s: GameSession = await _playing("ha_noi", 1)
	var p: Player = s.players[0]
	await _until_active(s)
	p.knock_out(s.level.tile_position(6, 3))
	_place(p, s.level.tile_position(6, 3))
	await run_until(s, func() -> bool: return s.hazards.lane.state == &"idle", 6.0)
	assert_eq(p.hits, 1)


func _apart(s: GameSession) -> float:
	return s.players[0].position.distance_to(s.players[1].position)


func test_two_cooks_hit_together_land_apart_and_can_walk() -> void:
	for case: Array in [["ha_noi", Vector3(-0.6, 0, -1.76), Vector3(-0.6, 0, -0.89)], ["sai_gon", Vector3(-2.88, 0, 0.31), Vector3(-2.03, 0, 0.31)]]:
		var s: GameSession = await _playing(case[0], 2)
		await _until_active(s)
		for i: int in 2:
			_place(s.players[i], case[i + 1])
		await run_until(s, func() -> bool: return s.players[0].hits > 0 and s.players[1].hits > 0, 5.0)
		assert_eq(s.players[0].hits + s.players[1].hits, 2, case[0])
		assert_ne(s.players[0].landing_tile(), s.players[1].landing_tile(), case[0])
		await run_until(s, func() -> bool: return s.players[0].stun_left <= 0.0 and s.players[1].stun_left <= 0.0, 3.0)
		assert_gt(_apart(s), 0.6, case[0])


func test_cooks_on_the_same_spot_come_apart() -> void:
	var s: GameSession = await _playing("ha_noi", 2)
	for p: Player in s.players:
		_place(p, s.level.tile_position(4, 3))
	await run_until(s, func() -> bool: return _apart(s) > 0.65, 2.0)
	assert_gt(_apart(s), 0.65)
	var from: Vector3 = s.players[0].position
	s.players[0].input.move = Vector2(0, 1)
	await run_until(s, func() -> bool: return false, 0.4)
	assert_gt(s.players[0].position.distance_to(from), 0.8, "free to walk")


func test_vessel_comes_back_to_the_dirty_return() -> void:
	var s: GameSession = await _playing("ha_noi", 1)
	var p: Player = s.players[0]
	assert_true(s.take_vessel("cup"))
	p.set_held(DishState.new("cup"))
	await _until_active(s)
	_place(p, s.level.tile_position(7, 4))
	await run_until(s, func() -> bool: return p.hits > 0, 4.0)
	await run_until(s, func() -> bool: return s.returning.is_empty(), 7.0)
	var dirty: int = 0
	for st: Station in s.stations:
		if st is ReturnStation and st.held is DishState and (st.held as DishState).dirty:
			dirty += 1
	assert_eq(dirty, 1)


func test_boats_dock_cross_and_hold_things() -> void:
	var s: GameSession = await _playing("hoi_an", 2)
	var boats: Array[BoatStation] = []
	for st: Station in s.stations:
		if st is BoatStation:
			boats.append(st)
	assert_eq(boats.size(), 2)
	var boat: BoatStation = boats[0]
	assert_eq(boat.tile, Vector2i(5, 2), "docked at the left bank")
	assert_eq(boats[1].tile, Vector2i(7, 4), "the other one at the right bank")
	var p: Player = s.players[0]
	_place(p, s.level.tile_position(4, 2))
	p.facing = Vector3(1, 0, 0)
	p.set_held(ItemState.new(&"tom"))
	await run_until(s, func() -> bool: return p.target == boat, 0.5)
	p.input.press_grab()
	await run_until(s, func() -> bool: return boat.held != null, 0.5)
	assert_true(boat.held is ItemState)
	await run_until(s, func() -> bool: return boat.crossing, 6.0)
	assert_null(s.station_at(Vector2i(5, 2)), "gone while crossing")
	assert_null(s.station_at(Vector2i(7, 2)))
	assert_false(boat.on_grab(p), "nothing can be taken on the way")
	await run_until(s, func() -> bool: return not boat.crossing, 4.0)
	assert_eq(s.station_at(Vector2i(7, 2)), boat)
	assert_almost_eq(boat.position.x, s.level.tile_position(7, 2).x, 0.001)
	var q: Player = s.players[1]
	_place(q, s.level.tile_position(8, 2))
	q.facing = Vector3(-1, 0, 0)
	await run_until(s, func() -> bool: return q.target == boat, 0.5)
	q.input.press_grab()
	await run_until(s, func() -> bool: return q.held != null, 0.5)
	assert_eq((q.held as ItemState).id, &"tom")


func test_food_goes_into_a_plate_on_a_boat() -> void:
	var s: GameSession = await _playing("hoi_an", 1)
	var boat: BoatStation = s.station_at(Vector2i(5, 2)) as BoatStation
	var plate := DishState.new("plate")
	boat.set_held(plate)
	var p: Player = s.players[0]
	p.set_held(ItemState.from_key("rau:whole:raw"))
	assert_true(boat.on_grab(p))
	assert_eq(plate.parts, ["rau:whole:raw"] as Array[String])


func test_boats_and_water_do_not_let_players_through() -> void:
	var s: GameSession = await _playing("hoi_an", 1)
	var p: Player = s.players[0]
	_place(p, s.level.tile_position(4, 2))
	p.input.move = Vector2(1, 0)
	await run_until(s, func() -> bool: return false, 1.0)
	assert_lt(p.position.x, s.level.tile_position(5, 2).x - 0.5)


func test_bots_leave_a_warned_lane() -> void:
	var s: GameSession = await _playing("sai_gon", 4)
	var director: BotDirector = BotDirector.attach(s)
	for i: int in 4:
		_place(s.players[i], s.level.tile_position(2 + 3 * i, 4))
	await run_until(s, func() -> bool: return s.hazards.lane.state == &"warning", 30.0)
	for i: int in 4:
		_place(s.players[i], s.level.tile_position(2 + 3 * i, 4))
	await run_until(s, func() -> bool: return s.hazards.lane.state == &"idle", 8.0)
	for p: Player in s.players:
		assert_eq(p.hits, 0, p.name)
	director.detach()


func test_new_layout_characters() -> void:
	assert_true(LevelValidator.is_floor("="))
	assert_false(LevelValidator.is_floor("-"))
	for id: String in ["ha_noi", "sai_gon", "hoi_an"]:
		var level: LevelConfig = LevelConfig.load_level(id)
		assert_false(level.hazard.is_empty(), id)
		assert_eq(LevelValidator.validate(level), [] as Array[String], id)
	var dry: LevelConfig = LevelConfig.load_level("ha_noi")
	for i: int in dry.layout.size():
		dry.layout[i] = dry.layout[i].replace("=", ".")
	assert_string_contains(str(LevelValidator.validate(dry)), "lane")
	var shore: LevelConfig = LevelConfig.load_level("hoi_an")
	shore.layout[2] = "P.1.T---..2.S"
	assert_string_contains(str(LevelValidator.validate(shore)), "two banks")
