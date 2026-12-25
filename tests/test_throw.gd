extends "res://tests/sim.gd"
## Throwing ingredients: where they land, aiming, catching, the floor, and bots.

const EAST := Vector3(1, 0, 0)
const WEST := Vector3(-1, 0, 0)
const NORTH := Vector3(0, 0, -1)


func _playing(level_id: String, players: int) -> GameSession:
	var s: GameSession = make_session(level_id, players)
	await run_until(s, func() -> bool: return s.phase == GameSession.Phase.PLAYING, 5.0)
	return s


func _place(p: Player, col: int, row: int, facing: Vector3 = EAST) -> void:
	p.position = p.session.level.tile_position(col, row)
	p.facing = facing
	p.reset_physics_interpolation()


func _frames(s: GameSession, n: int) -> void:
	var until: int = s.tick_count + n
	await run_until(s, func() -> bool: return s.tick_count >= until, 60.0)


func _item(key: String) -> ItemState:
	return ItemState.from_key(key)


func _solve(s: GameSession, col: int, row: int, dir: Vector3, key: String = "bun:whole:raw") -> Dictionary:
	return ThrowSolver.solve(s, s.level.tile_position(col, row), dir, _item(key), 0.0)


## Presses the work button, waits, lets go and waits for the item to come down.
func _throw(s: GameSession, p: Player) -> void:
	p.input.interact_held = true
	await _frames(s, 10)
	p.input.interact_held = false
	await _frames(s, 2)
	await run_until(s, func() -> bool: return s.flying.is_empty(), 3.0)


func test_over_the_rails_onto_the_far_counter() -> void:
	var s: GameSession = await _playing("ha_noi", 1)
	var land: Dictionary = _solve(s, 4, 3, EAST)
	assert_eq(land.kind, &"station")
	assert_eq((land.station as Station).tile, Vector2i(8, 3))
	assert_almost_eq(float(land.distance), 3.8, 0.06)
	# Filled meanwhile: flown over, onto the floor behind.
	(land.station as Station).set_held(_item("hanh:whole:raw"))
	land = _solve(s, 4, 3, EAST)
	assert_eq(land.kind, &"floor")
	assert_eq(s.tile_at(land.at).y, 3)
	assert_gt(s.tile_at(land.at).x, 8)


func test_hoi_an_bank_to_bank_and_into_the_river() -> void:
	var s: GameSession = await _playing("hoi_an", 1)
	var land: Dictionary = _solve(s, 4, 1, EAST)
	assert_eq(land.kind, &"floor")
	assert_gt(s.tile_at(land.at).x, 7, "on the far bank")
	assert_eq(_solve(s, 1, 1, EAST).kind, &"lost", "short of the other bank")


func test_closed_board_is_flown_over_and_a_wall_refuses() -> void:
	var s: GameSession = await _playing("ha_noi", 1)
	var land: Dictionary = _solve(s, 9, 3, NORTH, "hanh:whole:raw")
	assert_eq(land.kind, &"station")
	assert_eq((land.station as Station).tile, Vector2i(9, 0))
	land = _solve(s, 9, 3, NORTH, "hanh:chopped:raw")
	assert_eq(land.kind, &"floor")
	assert_eq(s.tile_at(land.at), Vector2i(9, 1), "clear of the board")
	assert_gte((land.at as Vector3).z - s.level.tile_position(9, 0).z, 0.75)
	assert_eq(_solve(s, 2, 1, NORTH).kind, &"none")

	var p: Player = s.players[0]
	_place(p, 2, 1, NORTH)
	p.set_held(_item("bun:whole:raw"))
	watch_signals(s)
	await _throw(s, p)
	assert_signal_emitted_with_parameters(s, "sfx", [&"deny", p.position])
	assert_not_null(p.held, "stays in hand")
	assert_eq(s.throws, 0)


func test_only_a_fresh_press_aims() -> void:
	var s: GameSession = await _playing("ha_noi", 1)
	var p: Player = s.players[0]
	_place(p, 4, 3)
	p.input.interact_held = true
	await _frames(s, 3)
	p.set_held(_item("bun:whole:raw"))
	await _frames(s, 3)
	assert_false(p.aiming, "held since before")
	p.input.interact_held = false
	await _frames(s, 2)
	assert_not_null(p.held)
	p.input.interact_held = true
	await _frames(s, 2)
	assert_true(p.aiming)
	var at: Vector3 = p.position
	p.input.move = Vector2(0, 1)
	p.input.press_dash()
	await _frames(s, 20)
	assert_almost_eq(p.position.distance_to(at), 0.0, 0.001, "stands still")
	assert_almost_eq(p.facing.z, 1.0, 0.001, "but turns")


func test_grab_cancels_the_aim() -> void:
	var s: GameSession = await _playing("ha_noi", 1)
	var p: Player = s.players[0]
	_place(p, 4, 3)
	p.set_held(_item("bun:whole:raw"))
	p.input.interact_held = true
	await _frames(s, 3)
	p.input.press_grab()
	await _frames(s, 2)
	assert_false(p.aiming)
	assert_null(p.held)
	assert_true(s.station_at(Vector2i(5, 3)).held is ItemState, "put down as usual")
	p.input.interact_held = false
	await _frames(s, 2)
	assert_eq(s.throws, 0)


func test_dishes_are_not_thrown() -> void:
	var s: GameSession = await _playing("ha_noi", 1)
	var p: Player = s.players[0]
	_place(p, 4, 3)
	p.set_held(DishState.new("bowl"))
	await _throw(s, p)
	assert_false(p.aiming)
	assert_true(p.held is DishState)
	assert_eq(s.throws, 0)


func test_stun_and_level_end_cancel_the_aim() -> void:
	var s: GameSession = await _playing("ha_noi", 1)
	var p: Player = s.players[0]
	_place(p, 4, 3)
	p.set_held(_item("bun:whole:raw"))
	p.input.interact_held = true
	await _frames(s, 3)
	p.knock_out(p.position)
	assert_false(p.aiming)
	await _frames(s, 90)
	p.set_held(_item("bun:whole:raw"))
	await _frames(s, 3)
	assert_false(p.aiming, "the button never came up")
	p.input.interact_held = false
	await _frames(s, 2)
	p.input.interact_held = true
	await _frames(s, 2)
	assert_true(p.aiming)
	p.halt()
	assert_false(p.aiming)


func test_letting_go_during_a_pause_does_not_throw() -> void:
	var s: GameSession = await _playing("ha_noi", 1)
	var p: Player = s.players[0]
	_place(p, 4, 3)
	p.set_held(_item("bun:whole:raw"))
	p.input.interact_held = true
	await _frames(s, 3)
	assert_true(p.aiming)
	get_tree().paused = true
	p.input.interact_held = false
	get_tree().paused = false
	await _frames(s, 3)
	assert_false(p.aiming)
	assert_not_null(p.held)
	assert_eq(s.throws, 0)


func test_catching() -> void:
	var s: GameSession = await _playing("ha_noi", 2)
	var p: Player = s.players[0]
	var q: Player = s.players[1]
	_place(p, 8, 6)
	_place(q, 11, 6)
	q.position.z += 0.5
	p.set_held(_item("bun:whole:raw"))
	assert_almost_eq(p.aim_direction().angle_to(q.position - p.position), 0.0, 0.001, "aim help")
	await _throw(s, p)
	assert_true(q.held is ItemState)
	assert_null(p.held)
	assert_eq(s.catches, 1)


func test_full_hands_are_flown_over() -> void:
	var s: GameSession = await _playing("ha_noi", 2)
	var p: Player = s.players[0]
	_place(p, 8, 6)
	_place(s.players[1], 11, 6)
	s.players[1].set_held(DishState.new("bowl"))
	p.set_held(_item("bun:whole:raw"))
	await _throw(s, p)
	assert_eq(s.catches, 0)
	assert_true(s.station_at(Vector2i(13, 6)).held is ItemState)


func test_into_a_pot_a_board_a_dish_a_mat_and_the_bin() -> void:
	var s: GameSession = await _playing("ha_noi", 1)
	var p: Player = s.players[0]
	_place(p, 3, 1, WEST)
	p.set_held(_item("bun:whole:raw"))
	await _throw(s, p)
	var pot: HeaterStation = s.station_at(Vector2i(0, 1)) as HeaterStation
	assert_true(pot.held is ItemState)
	assert_not_null(pot.timer, "cooking")

	_place(p, 9, 3, NORTH)
	p.set_held(_item("hanh:whole:raw"))
	await _throw(s, p)
	assert_true(s.station_at(Vector2i(9, 0)).held is ItemState)

	var bowl := DishState.new("bowl")
	s.station_at(Vector2i(8, 3)).set_held(bowl)
	_place(p, 4, 3)
	p.set_held(_item("bun:whole:cooked"))
	await _throw(s, p)
	assert_eq(bowl.parts, ["bun:whole:cooked"] as Array[String])

	_place(p, 10, 1)
	p.set_held(_item("banh_trang:whole:raw"))
	await _throw(s, p)
	var mat: DishState = s.station_at(Vector2i(13, 1)).held as DishState
	assert_not_null(mat)
	assert_eq(mat.parts, ["banh_trang:whole:raw"] as Array[String])

	var bin: Station = s.station_at(Vector2i(12, 0))
	assert_true(bin.can_receive(_item("bun:whole:raw")))
	_place(p, 12, 3, NORTH)
	p.set_held(_item("bun:whole:raw"))
	await _throw(s, p)
	assert_null(p.held)
	assert_null(bin.held)
	assert_true(s.loose.is_empty())


func test_some_stations_never_take_a_throw() -> void:
	var s: GameSession = await _playing("ha_noi", 1)
	for st: Station in s.stations:
		if st is CrateStation or st is StackStation or st is SinkStation or st is PhinStation \
				or st is ServeStation or st is ReturnStation or st is StockStation:
			assert_false(st.can_receive(_item("bun:whole:raw")), st.name)


func test_floor_pick_up_cap_and_splash() -> void:
	var s: GameSession = await _playing("hoi_an", 1)
	var p: Player = s.players[0]
	_place(p, 1, 5)
	var l: LooseItem = s.drop(_item("tom:whole:raw"), p.position + Vector3(0.8, 0, 0))
	await _frames(s, 2)
	assert_eq(p.loose_target, l)
	p.input.press_grab()
	await _frames(s, 2)
	assert_eq((p.held as ItemState).id, &"tom")
	assert_true(s.loose.is_empty())
	assert_null(p.loose_target)

	_place(p, 1, 1)
	watch_signals(s)
	await _throw(s, p)
	assert_null(p.held)
	assert_true(s.loose.is_empty(), "in the river")
	assert_signal_emitted(s, "sfx")

	var first: LooseItem = s.drop(_item("rau:whole:raw"), s.level.tile_position(2, 5))
	for i: int in 10:
		s.drop(_item("rau:whole:raw"), s.level.tile_position(3, 5))
	assert_eq(s.loose.size(), 10)
	assert_false(s.loose.has(first), "the oldest goes")


func test_loose_item_on_the_rails_is_run_over() -> void:
	var s: GameSession = await _playing("ha_noi", 1)
	s.drop(_item("bun:whole:raw"), s.level.tile_position(6, 3))
	s.drop(_item("bun:whole:raw"), s.level.tile_position(3, 3))
	await run_until(s, func() -> bool: return s.hazards.lane.state == &"warning", 40.0)
	assert_eq(s.loose.size(), 2)
	await run_until(s, func() -> bool: return s.hazards.lane.state == &"idle", 8.0)
	assert_eq(s.loose.size(), 1)


func test_flight_passes_over_the_train() -> void:
	var s: GameSession = await _playing("ha_noi", 1)
	var p: Player = s.players[0]
	await run_until(s, func() -> bool: return s.hazards.lane.state == &"active", 40.0)
	# Over the counters, and from the very edge of the rails.
	for spot: Vector2i in [Vector2i(4, 3), Vector2i(5, 1)]:
		_place(p, spot.x, spot.y)
		p.set_held(_item("bun:whole:raw"))
		p.input.interact_held = true
		await get_tree().physics_frame
		await get_tree().physics_frame
		p.input.interact_held = false
		var lowest: float = INF
		var over: int = 0
		for i: int in 60:
			await get_tree().physics_frame
			for f: FlyingItem in s.flying:
				if absf(f.position.x - s.hazards.center) < 0.84:
					over += 1
					lowest = minf(lowest, f.position.y)
		assert_gt(over, 0, "from %s" % spot)
		assert_gt(lowest, 1.7, "above the roof, from %s" % spot)


func test_bot_throws_only_when_it_is_worth_it() -> void:
	var s: GameSession = await _playing("ha_noi", 2)
	var director: BotDirector = BotDirector.attach(s)
	director.detach()
	var p: Player = s.players[0]
	var pot: Station = s.station_at(Vector2i(0, 1))
	_place(s.players[1], 10, 6)
	_place(p, 4, 1, WEST)
	p.set_held(_item("bun:whole:raw"))
	assert_true(director.can_throw(p, pot))
	director.throws = false
	assert_false(director.can_throw(p, pot), "switched off")
	director.throws = true
	_place(s.players[1], 2, 1)
	assert_false(director.can_throw(p, pot), "someone would catch it")
	_place(s.players[1], 10, 6)
	_place(p, 2, 1, WEST)
	assert_false(director.can_throw(p, pot), "near enough to carry")


func test_bots_throw_while_cooking() -> void:
	var s: GameSession = await _playing("ha_noi", 2)
	var director: BotDirector = BotDirector.attach(s)
	await run_until(s, func() -> bool: return s.throws >= 3 and s.score.served_count >= 2, 200.0)
	assert_gte(s.throws, 3)
	assert_gte(s.score.served_count, 2)
	assert_lt(director.longest_stall, 40.0)
	director.detach()
