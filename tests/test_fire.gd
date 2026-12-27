extends "res://tests/sim.gd"
## Fire and the extinguisher. The session is stepped by hand, one tick at a time.
##
## xe_banh_mi, which has a stand and no events:
##   #mpcdrTCCTX#
##   G..1....2..V
##   G..3....4..V
##   #KKLsiTDMTT#

const DT: float = 1.0 / 60.0
const EAST := Vector3(1, 0, 0)
const WEST := Vector3(-1, 0, 0)
const NORTH := Vector3(0, 0, -1)
const SOUTH := Vector3(0, 0, 1)

var s: GameSession
var p: Player


func _start(level_id: String = "xe_banh_mi", players: int = 2) -> void:
	s = make_session(level_id, players)
	s.set_physics_process(false)
	_run(GameSession.COUNTDOWN_TIME + 0.1)
	p = s.players[0]


func _run(seconds: float) -> void:
	for i: int in roundi(seconds / DT):
		s.step(DT)


func _at(col: int, row: int) -> Station:
	return s.station_at(Vector2i(col, row))


func _place(who: Player, col: int, row: int, facing: Vector3) -> void:
	who.position = s.level.tile_position(col, row)
	who.facing = facing
	who.reset_physics_interpolation()
	_run(DT)


func _grab(who: Player = null) -> void:
	(who if who != null else p).input.press_grab()
	_run(DT)


func _spray(seconds: float) -> void:
	p.input.interact_held = true
	_run(seconds)
	p.input.interact_held = false
	_run(DT)


func _item(key: String) -> ItemState:
	return ItemState.from_key(key)


func _dish(vessel: String, parts: Array = []) -> DishState:
	var d := DishState.new(vessel)
	d.parts.assign(parts)
	return d


func _take_extinguisher() -> void:
	s.fires.stand.set_held(null)
	p.set_held(s.fires.extinguisher)


func _burning() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for st: Station in s.fires.stations():
		out.append(st.tile)
	return out


func test_every_level_but_the_first_has_a_stand() -> void:
	for id: String in LevelConfig.all_ids():
		_start(id)
		var stands: Array = s.stations.filter(func(st: Station) -> bool: return st is StandStation)
		if id == "pho_sang":
			assert_eq(stands.size(), 0, id)
			assert_null(s.fires, id)
		else:
			assert_eq(stands.size(), 1, id)
			assert_eq(s.fires.stand.held, s.fires.extinguisher, id)
		for st: Station in s.stations:
			assert_eq(st.can_burn(), not st.code in ["V", "W", "U", "X", "M", "boat"], "%s %s" % [id, st.code])


func test_two_stands_are_an_error() -> void:
	var level: LevelConfig = LevelConfig.load_level("xe_banh_mi")
	level.layout[3] = "#KKLsiTDMMT#"
	assert_string_contains(str(LevelValidator.validate(level)), "extinguisher stand")


func test_forgotten_food_lights_the_stove() -> void:
	_start()
	watch_signals(s)
	var grill: HeaterStation = _at(0, 1) as HeaterStation
	grill.set_held(_item("banh_mi:whole:raw"))
	_run(12.1)
	assert_eq((grill.held as ItemState).heat, ItemState.Heat.BURNT)
	_run(4.7)
	assert_false(grill.burning, "not yet")
	assert_gt(grill.overheat, 4.0)
	_run(0.3)
	assert_true(grill.burning)
	assert_true(s.fires.is_burning(grill))
	assert_eq(s.fires.strength(grill), 1.0)
	assert_signal_emitted_with_parameters(s, "event_changed", [&"fire", true])


func test_no_fire_on_the_first_level() -> void:
	_start("pho_sang")
	var pot: HeaterStation = null
	for st: Station in s.stations:
		if st is HeaterStation:
			pot = st
	pot.set_held(_item("banh_pho:whole:raw"))
	_run(30.0)
	assert_eq((pot.held as ItemState).heat, ItemState.Heat.BURNT)
	assert_false(pot.burning)
	assert_eq(pot.overheat, 0.0)


func test_taking_it_off_or_a_blackout_stops_the_clock() -> void:
	_start()
	var grill: HeaterStation = _at(0, 1) as HeaterStation
	var burnt: ItemState = _item("banh_mi:whole:burnt")
	grill.set_held(burnt)
	_run(4.0)
	s.blackout = true
	_run(10.0)
	assert_false(grill.burning, "no clock in the dark")
	s.blackout = false
	grill.set_held(null)
	_run(3.0)
	grill.set_held(burnt)
	_run(4.8)
	assert_false(grill.burning, "starts over")
	_run(0.4)
	assert_true(grill.burning)


func test_fire_spreads_to_neighbours_only() -> void:
	_start()
	s.fires.ignite(_at(0, 1))
	_run(6.8)
	assert_eq(_burning(), [Vector2i(0, 1)] as Array[Vector2i])
	_run(0.4)
	assert_eq(_burning(), [Vector2i(0, 1), Vector2i(0, 2)] as Array[Vector2i])
	_run(30.0)
	assert_eq(s.fires.count(), 2, "not round a corner nor over the floor")


func test_the_bin_and_the_stand_stop_fire() -> void:
	_start()
	s.fires.ignite(_at(9, 0))
	s.fires.ignite(_at(9, 3))
	_run(7.2)
	assert_has(_burning(), Vector2i(8, 0))
	assert_has(_burning(), Vector2i(10, 3))
	assert_false(_at(10, 0).burning, "the bin")
	assert_false(_at(8, 3).burning, "the stand")
	s.fires.ignite(_at(10, 0))
	s.fires.ignite(_at(8, 3))
	s.fires.ignite(_at(11, 1))
	assert_eq(s.fires.count(), 4)


func test_fire_is_slower_for_one_player_and_capped() -> void:
	_start("xe_banh_mi", 1)
	s.fires.ignite(_at(0, 1))
	_run(10.3)
	assert_eq(s.fires.count(), 1)
	_run(0.4)
	assert_eq(s.fires.count(), 2)
	for st: Station in s.stations:
		s.fires.ignite(st)
	assert_eq(s.fires.count(), 10)


func test_a_burning_station_cannot_be_used() -> void:
	_start()
	var counter: Station = _at(6, 0)
	s.fires.ignite(counter)
	_place(p, 6, 1, NORTH)
	assert_eq(p.target, counter)
	p.set_held(_item("rau:whole:raw"))
	_grab()
	assert_null(counter.held)
	assert_not_null(p.held)
	assert_false(counter.can_receive(p.held as ItemState), "throws fly over")
	assert_ne(ThrowSolver.solve(s, s.level.tile_position(6, 2), NORTH, p.held as ItemState, 0.0).station, counter)
	p.set_held(null)
	var board: Station = _at(7, 0)
	board.set_held(_item("thit_nuong:whole:raw"))
	s.fires.ignite(board)
	_place(p, 7, 1, NORTH)
	p.input.interact_held = true
	_run(1.0)
	assert_eq(p.action, &"")
	assert_eq((board.held as ItemState).chop_progress, 0.0)
	_grab()
	assert_null(p.held)
	var phin: Station = _at(1, 3)
	var cup: DishState = _dish("cup")
	phin.set_held(cup)
	s.fires.ignite(phin)
	_run(3.0)
	assert_eq(cup.drip_progress, 0.0, "no dripping")


func test_what_burns_and_what_is_left() -> void:
	_start()
	var item: ItemState = _item("thit_nuong:chopped:raw")
	_at(6, 0).set_held(item)
	s.fires.ignite(_at(6, 0))
	assert_eq(_at(6, 0).held, item)
	assert_eq(item.heat, ItemState.Heat.BURNT)
	_at(9, 0).set_held(ItemState.new(&"goi_cuon"))
	s.fires.ignite(_at(9, 0))
	assert_null(_at(9, 0).held, "a roll is gone")
	var plate: DishState = _dish("plate", ["banh_mi:whole:cooked"])
	_at(6, 3).set_held(plate)
	s.fires.ignite(_at(6, 3))
	assert_eq(_at(6, 3).held, plate)
	assert_true(plate.is_empty())
	assert_false(plate.dirty, "vessels are endless here")


func test_vessels_are_never_lost() -> void:
	_start("mua_mua")
	var before: Dictionary = {}
	for vessel: String in s.level.dishes:
		before[vessel] = count_vessels(s, vessel)
	var counters: Array = s.stations.filter(func(st: Station) -> bool: return st.code == "T")
	assert_true(s.take_vessel("bowl"))
	assert_true(s.take_vessel("bowl"))
	assert_true(s.take_vessel("plate"))
	var full: DishState = _dish("bowl", ["banh_pho:whole:cooked"])
	var empty: DishState = _dish("bowl")
	var dirty: DishState = _dish("plate")
	dirty.dirty = true
	for pair: Array in [[0, full], [1, empty], [2, dirty]]:
		(counters[pair[0]] as Station).set_held(pair[1])
		s.fires.ignite(counters[pair[0]] as Station)
	assert_true(full.is_empty())
	assert_true(full.dirty)
	assert_false(empty.dirty)
	assert_true(dirty.dirty)
	var mat: RollStation = null
	for st: Station in s.stations:
		if st is RollStation:
			mat = st
	mat.receive(_item("banh_trang:whole:raw"))
	s.fires.ignite(mat)
	assert_null(mat.held)
	for vessel: String in s.level.dishes:
		assert_eq(count_vessels(s, vessel), int(before[vessel]), vessel)


func test_the_extinguisher_is_saved_from_a_burning_counter() -> void:
	_start()
	var counter: Station = _at(6, 0)
	s.fires.stand.set_held(null)
	counter.set_held(s.fires.extinguisher)
	s.fires.ignite(counter)
	assert_eq(counter.held, s.fires.extinguisher)
	_place(p, 6, 1, NORTH)
	p.set_held(_item("rau:whole:raw"))
	_grab()
	assert_eq(counter.held, s.fires.extinguisher, "full hands")
	p.set_held(null)
	_grab()
	assert_eq(p.held, s.fires.extinguisher)
	_grab()
	assert_eq(p.held, s.fires.extinguisher, "not put back into the fire")


func test_spraying_puts_a_fire_out() -> void:
	_start()
	watch_signals(s)
	var counter: Station = _at(6, 0)
	s.fires.ignite(counter)
	_take_extinguisher()
	_place(p, 6, 2, NORTH)
	_spray(1.0)
	assert_almost_eq(s.fires.strength(counter), 1.0 - 1.0 / 1.5, 0.05)
	_run(0.6)
	assert_almost_eq(s.fires.strength(counter), 1.0 - 1.0 / 1.5 + 0.2, 0.05, "recovers at half speed")
	p.input.interact_held = true
	_run(0.1)
	assert_eq(p.action, &"spray")
	p.input.press_dash()
	_run(0.1)
	assert_eq(p.dash_left, 0.0, "no dash while spraying")
	_run(0.7)
	p.input.interact_held = false
	_run(DT)
	assert_eq(p.action, &"")
	assert_false(counter.burning)
	assert_eq(s.fires.count(), 0)
	assert_signal_emitted_with_parameters(s, "event_changed", [&"fire", false])
	s.fires.ignite(counter)
	assert_false(counter.burning, "safe for a while")
	_run(5.1)
	s.fires.ignite(counter)
	assert_true(counter.burning)


func test_spray_range_and_angle() -> void:
	_start()
	var counter: Station = _at(6, 0)
	s.fires.ignite(counter)
	_take_extinguisher()
	var at: Vector3 = counter.position
	for case: Array in [[Vector3(0, 0, 2.5), NORTH, false], [Vector3(0, 0, 2.3), NORTH, true],
			[Vector3(0, 0, 1.5), SOUTH, false], [Vector3(0, 0, 1.5), EAST, false],
			[Vector3(0, 0, 1.5), NORTH.rotated(Vector3.UP, deg_to_rad(38.0)), true],
			[Vector3(0, 0, 1.5), NORTH.rotated(Vector3.UP, deg_to_rad(42.0)), false]]:
		p.position = at + (case[0] as Vector3)
		p.facing = case[1]
		assert_eq(s.fires.spray(p, DT), case[2], str(case))


func test_put_out_food_stays_but_does_not_light_the_stove_again() -> void:
	_start()
	var grill: HeaterStation = _at(0, 1) as HeaterStation
	grill.set_held(_item("banh_mi:whole:burnt"))
	_run(5.2)
	assert_true(grill.burning)
	_take_extinguisher()
	_place(p, 1, 1, WEST)
	_spray(1.7)
	assert_false(grill.burning)
	assert_not_null(grill.held)
	_run(12.0)
	assert_false(grill.burning, "time to carry the extinguisher back first")
	s.fires.ignite(grill)
	assert_true(grill.burning, "a neighbour can still set it on fire")
	s.fires.spray(p, 5.0)
	assert_false(grill.burning)
	_run(5.1)
	grill.set_held(_item("banh_mi:whole:burnt"))
	_run(5.2)
	assert_true(grill.burning, "new food forgotten there burns like the first")


func test_burnt_food_cannot_be_chopped() -> void:
	_start()
	var board: Station = s.stations.filter(func(x: Station) -> bool: return x is BoardStation)[0]
	board.set_held(_item("dua_leo:whole:raw"))
	s.fires.ignite(board)
	board.set_burning(false)
	assert_eq(board.on_interact(p, DT), &"")


func test_fire_spreads_and_is_fought_in_the_dark() -> void:
	_start()
	s.blackout = true
	s.fires.ignite(_at(0, 1))
	_run(7.2)
	assert_eq(s.fires.count(), 2)
	_take_extinguisher()
	_place(p, 1, 1, Vector3(-1, 0, 0.5).normalized())
	_spray(2.0)
	assert_eq(s.fires.count(), 0)


func test_the_extinguisher_cannot_be_thrown_or_binned() -> void:
	_start()
	_take_extinguisher()
	_place(p, 6, 1, NORTH)
	p.input.interact_held = true
	_run(0.3)
	assert_false(p.aiming)
	p.input.interact_held = false
	_run(0.3)
	assert_eq(p.held, s.fires.extinguisher)
	assert_eq(s.flying.size(), 0)
	_place(p, 10, 1, NORTH)
	_grab()
	assert_eq(p.held, s.fires.extinguisher, "not into the bin")
	_place(p, 6, 1, NORTH)
	_grab()
	assert_eq(_at(6, 0).held, s.fires.extinguisher, "onto a counter")
	_grab()
	_place(p, 8, 2, SOUTH)
	_grab()
	assert_eq(s.fires.stand.held, s.fires.extinguisher)


func test_the_extinguisher_goes_on_a_boat() -> void:
	_start("hoi_an")
	var boat: BoatStation = _at(5, 2) as BoatStation
	_take_extinguisher()
	assert_true(boat.on_grab(p))
	assert_eq(boat.held, s.fires.extinguisher)
	assert_false(boat.can_receive(_item("tom:whole:raw")))
	assert_true(boat.on_grab(p))
	assert_eq(p.held, s.fires.extinguisher)


func test_no_station_minds_the_extinguisher() -> void:
	var seen: Dictionary = {}
	for id: String in LevelConfig.all_ids():
		if id == "pho_sang":
			continue
		_start(id)
		_take_extinguisher()
		for st: Station in s.stations:
			var held: RefCounted = st.held
			var accepts: bool = held == null and (st.code in ["T", "boat", "M"])
			assert_eq(st.on_grab(p), accepts, "%s %s" % [id, st.code])
			st.on_interact(p, DT)
			if accepts:
				assert_true(st.on_grab(p), "taken back")
			assert_eq(p.held, s.fires.extinguisher)
			seen[st.code] = true
			# A dish or an ingredient in hand against an extinguisher standing here.
			if st.code in ["T", "boat", "M"]:
				st.set_held(s.fires.extinguisher)
				for other: RefCounted in [_dish("bowl"), _item("hanh:whole:raw")]:
					p.set_held(other)
					assert_false(st.on_grab(p), "%s %s" % [id, st.code])
				st.set_held(held)
				p.set_held(s.fires.extinguisher)
	for code: String in ["V", "W", "U", "X", "M", "K", "R", "T", "P", "C", "boat"]:
		assert_true(seen.has(code), code)


func test_a_train_sends_the_extinguisher_home() -> void:
	_start("ha_noi")
	_take_extinguisher()
	while s.hazards.lane.state != &"active":
		_run(0.1)
	p.position = s.level.tile_position(6, 3)
	for i: int in 600:
		if p.hits > 0:
			break
		_run(DT)
	assert_eq(p.hits, 1)
	assert_null(p.held)
	assert_eq(s.fires.stand.held, s.fires.extinguisher)


func test_one_bot_fights_the_fire_and_takes_the_extinguisher_home() -> void:
	_start("xe_banh_mi", 2)
	var director: BotDirector = BotDirector.attach(s)
	for spot: Vector2i in [Vector2i(0, 1), Vector2i(9, 3)]:
		s.fires.ignite(s.station_at(spot))
	_run(0.5)
	var hero: BotBrain = director.firefighter
	assert_not_null(hero)
	for i: int in 30 * 60:
		s.step(DT)
		if director.firefighter != null:
			assert_eq(director.firefighter, hero)
		if director.firefighter == null:
			break
	assert_eq(s.fires.count(), 0)
	assert_eq(s.fires.stand.held, s.fires.extinguisher)
	assert_null(director.firefighter)
	director.detach()


func test_bots_leave_the_fire_to_people() -> void:
	var slots: Array[PlayerSlot] = [PlayerSlot.new(0, -1), PlayerSlot.new(1, -2)]
	s = GameSession.create("xe_banh_mi", slots, 1)
	add_child_autofree(s)
	s.set_physics_process(false)
	_run(3.1)
	var director: BotDirector = BotDirector.attach(s)
	s.fires.ignite(_at(0, 1))
	_run(5.0)
	assert_null(director.firefighter)
	assert_eq(s.fires.stand.held, s.fires.extinguisher)
	director.detach()
