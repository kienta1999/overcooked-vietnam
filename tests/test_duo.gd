extends "res://tests/sim.gd"
## One person with two cooks: what counts as one player, switching, and the work the cook
## left behind carries on with. The scripted input is a BotInput without a brain.
##
## ha_noi, the level split by the rails:
##   #nwryf==cCCsX#
##   P.....==.....R
##   G.1..T==T..2.R
##   ...
##   W.....==.....T
##   #UMBDL==KKAqT#

const EAST := Vector3(1, 0, 0)
const WEST := Vector3(-1, 0, 0)
const NORTH := Vector3(0, 0, -1)
const SOUTH := Vector3(0, 0, 1)
## Station, the floor tile to work it from and the way to face there.
const CHOP := [Vector2i(9, 0), Vector2i(9, 1), NORTH]
const WHISK := [Vector2i(10, 7), Vector2i(10, 6), SOUTH]
const WASH := [Vector2i(0, 6), Vector2i(1, 6), WEST]
const ROLL := [Vector2i(13, 1), Vector2i(12, 1), EAST]

var s: GameSession
var duo: Duo


func after_each() -> void:
	super()
	get_tree().paused = false
	for code: Key in [KEY_Q, KEY_TAB]:
		_key(code, false)
	for device: int in [3, 4]:
		for button: JoyButton in [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER]:
			_button(device, button, false)


static func _slot(device: int = -2, index: int = 0) -> PlayerSlot:
	var slot := PlayerSlot.new(index, device)
	slot.partner = 5
	return slot


func _create(level_id: String, slots: Array[PlayerSlot]) -> GameSession:
	var out: GameSession = GameSession.create(level_id, slots, 1)
	add_child_autofree(out)
	return out


func _start(level_id: String = "ha_noi", device: int = -2) -> void:
	s = _create(level_id, [_slot(device)] as Array[PlayerSlot])
	duo = s.duo
	await run_until(s, func() -> bool: return s.phase == GameSession.Phase.PLAYING, 5.0)


func _frames(n: int) -> void:
	var until: int = s.tick_count + n
	await run_until(s, func() -> bool: return s.tick_count >= until, 60.0)


func _switch() -> void:
	duo.active.input.press_switch()
	await _frames(2)


func _place(p: Player, col: int, row: int, facing: Vector3) -> void:
	p.position = s.level.tile_position(col, row)
	p.facing = facing
	p.reset_physics_interpolation()


func _at(tile: Vector2i) -> Station:
	return s.station_at(tile)


func _item(key: String) -> ItemState:
	return ItemState.from_key(key)


## Something to work on for each kind of held work.
func _raw(spot: Array) -> RefCounted:
	if spot == CHOP:
		return _item("hanh:whole:raw")
	if spot == WHISK:
		return _item("trung:whole:raw")
	var dish := DishState.new("bowl" if spot == WASH else "roll")
	if spot == WASH:
		dish.dirty = true
	else:
		dish.parts.assign(s.book.parts_of("cuon_nong"))
	return dish


## The active cook starts working at the spot and keeps the button down.
func _work_at(spot: Array) -> Station:
	var station: Station = _at(spot[0])
	station.set_held(_raw(spot))
	var tile: Vector2i = spot[1]
	_place(duo.active, tile.x, tile.y, spot[2])
	duo.active.input.interact_held = true
	await _frames(20)
	return station


func _marker(p: Player) -> CookMarker:
	for child: Node in p.get_children():
		if child is CookMarker:
			return child
	return null


func test_two_cooks_are_one_player() -> void:
	await _start()
	var alone: GameSession = _create("ha_noi", [PlayerSlot.new(0, -2)] as Array[PlayerSlot])
	assert_eq(s.players.size(), 2)
	assert_eq(s.player_count, 1)
	assert_eq(s.result().players, 1)
	assert_eq(s.queue.interval, alone.queue.interval)
	assert_eq(s.queue.patience_scale, alone.queue.patience_scale)
	assert_eq(s.score.thresholds, alone.score.thresholds)
	assert_eq(s.hazards.lane.every, alone.hazards.lane.every)
	assert_eq(s.fires._spread_time, alone.fires._spread_time)
	var first: Player = s.players[0]
	var second: Player = s.players[1]
	assert_same(first.slot, second.slot)
	assert_ne(first.input, second.input)
	assert_eq([first.seat, first.look, second.seat, second.look], [0, 0, 1, 5])
	assert_eq(s.tile_at(second.position), s.tile_at(s.spawns[1]))
	assert_same(duo.active, first)
	assert_same(duo.resting, second)
	assert_true(second.input.parked)
	assert_true(_marker(first).visible)
	assert_false(_marker(second).visible)
	await _switch()
	assert_false(_marker(first).visible)
	assert_true(_marker(second).visible)


func test_a_lone_player_in_the_second_seat_gets_another_colour() -> void:
	var one: GameSession = _create("pho_sang", [_slot(-2, 1)] as Array[PlayerSlot])
	assert_eq([one.players[0].seat, one.players[1].seat], [1, 0])


func test_two_or_more_people_never_get_a_duo() -> void:
	var two: GameSession = _create("pho_sang", [_slot(-2, 0), PlayerSlot.new(1, -2)] as Array[PlayerSlot])
	assert_null(two.duo)
	assert_eq(two.players.size(), 2)
	assert_eq(two.player_count, 2)
	var one: GameSession = _create("pho_sang", [PlayerSlot.new(0, -2)] as Array[PlayerSlot])
	assert_null(one.duo)
	assert_eq(one.players.size(), 1)
	assert_null(_marker(one.players[0]))


func test_switching_moves_control() -> void:
	await _start()
	watch_signals(s)
	watch_signals(duo)
	var first: Player = duo.active
	var second: Player = duo.resting
	var at: Array[Vector3] = [first.position, second.position]
	first.input.move = Vector2(0, 1)
	await _frames(10)
	assert_gt(first.position.distance_to(at[0]), 0.3)
	assert_almost_eq(second.position.distance_to(at[1]), 0.0, 0.001)
	await _switch()
	assert_same(duo.active, second)
	assert_eq(duo.switches, 1)
	assert_signal_emitted_with_parameters(duo, "switched", [second])
	assert_signal_emitted_with_parameters(s, "sfx", [&"switch", second.position])
	await _frames(20)
	var rest: Vector3 = first.position
	second.input.move = Vector2(0, 1)
	await _frames(10)
	assert_gt(second.position.distance_to(at[1]), 0.3)
	assert_almost_eq(first.position.distance_to(rest), 0.0, 0.001, "stands still")
	assert_false(first._highlight.visible)
	await _switch()
	assert_same(duo.active, first)


func test_held_work_carries_on_and_ends_by_itself() -> void:
	await _start()
	for spot: Array in [CHOP, WHISK, WASH, ROLL]:
		var cook: Player = duo.active
		var station: Station = await _work_at(spot)
		var label: String = "station %s" % station.code
		assert_ne(cook.action, &"", label)
		var before: float = station.progress()
		await _switch()
		assert_true(cook.input.keep_working, label)
		await _frames(30)
		assert_gt(station.progress(), before, label)
		assert_false(cook.can_catch(), label + ": busy")
		await _frames(200)
		assert_eq(station.progress(), -1.0, label + ": done")
		assert_false(cook.input.keep_working, label)
		assert_eq(cook.action, &"", label)
		assert_true(cook.can_catch(), label)
		# The next thing on the same station is not started by itself.
		station.set_held(_raw(spot))
		await _frames(30)
		assert_eq(station.progress(), -1.0, label + ": left alone")
		station.set_held(null)
		await _switch()
		duo.active.input.interact_held = false
		await _frames(2)


func test_something_else_on_the_station_is_not_started() -> void:
	await _start()
	var cook: Player = duo.active
	var sink: Station = await _work_at(WASH)
	await _switch()
	# Swapped before the first bowl is clean: straight on to the next one is not allowed.
	sink.set_held(_raw(WASH))
	await _frames(30)
	assert_false(cook.input.keep_working)
	assert_lt((sink.held as DishState).wash_progress, 0.02)


func test_coming_back_stops_the_automatic_work() -> void:
	await _start()
	var cook: Player = duo.active
	var board: Station = await _work_at(CHOP)
	await _switch()
	await _switch()
	assert_same(duo.active, cook)
	assert_false(cook.input.keep_working)
	var at: float = board.progress()
	await _frames(20)
	assert_eq(board.progress(), at)
	assert_eq(cook.action, &"")


func test_a_held_button_goes_on_chopping_but_never_throws() -> void:
	await _start()
	var first: Player = duo.active
	var second: Player = duo.resting
	var board: Station = _at(CHOP[0])
	board.set_held(_item("hanh:whole:raw"))
	_place(second, 9, 1, NORTH)
	_place(first, 4, 3, EAST)
	first.set_held(_item("bun:whole:raw"))
	# The button is down before the switch and stays down: the new cook chops.
	first.input.interact_held = true
	await _frames(5)
	assert_true(first.aiming)
	first.input.press_switch()
	second.input.interact_held = true
	await _frames(20)
	assert_false(first.aiming, "the throw is cancelled")
	assert_true(first.held is ItemState, "and the item stays in the hand")
	assert_false(first.input.keep_working)
	assert_eq(second.action, &"chop")
	# Back with the button still down: the cook with the item does not aim.
	second.input.press_switch()
	first.input.interact_held = true
	await _frames(10)
	assert_false(first.aiming)
	first.input.interact_held = false
	await _frames(10)
	assert_eq(s.throws, 0)
	first.input.interact_held = true
	await _frames(3)
	assert_true(first.aiming, "a fresh press does")


func test_presses_waiting_at_the_switch_are_dropped() -> void:
	await _start()
	var first: Player = duo.active
	var second: Player = duo.resting
	for p: Player in s.players:
		p.set_held(DishState.new("bowl"))
	_place(first, 4, 3, EAST)
	_place(second, 9, 3, WEST)
	await _frames(2)
	first.input.press_grab()
	first.input.press_dash()
	first.input.press_switch()
	var at: Array[Vector3] = [first.position, second.position]
	await _frames(20)
	assert_same(duo.active, second)
	assert_not_null(first.held)
	assert_not_null(second.held)
	assert_eq([first.position, second.position], at)


func test_the_resting_cook_catches() -> void:
	await _start()
	var first: Player = duo.active
	var second: Player = duo.resting
	_place(second, 10, 6, WEST)
	_place(first, 4, 6, EAST)
	var item: ItemState = _item("bun:whole:raw")
	first.set_held(item)
	await _frames(2)
	first.input.interact_held = true
	await _frames(5)
	first.input.interact_held = false
	await _frames(2)
	await run_until(s, func() -> bool: return s.flying.is_empty(), 3.0)
	assert_same(second.held, item)
	assert_eq(s.catches, 1)


func test_a_hit_cook_can_be_left_and_taken() -> void:
	await _start()
	var first: Player = duo.active
	await _work_at(CHOP)
	await _switch()
	assert_true(first.input.keep_working)
	# Hit while resting: the work is over.
	first.knock_out(s.level.tile_position(3, 3))
	await _frames(2)
	assert_false(first.input.keep_working)
	assert_gt(first.stun_left, 0.0)
	await _switch()
	assert_same(duo.active, first, "taken over while down")
	await _switch()
	assert_same(duo.resting, first, "and left again")
	# Hit while active.
	var second: Player = duo.active
	second.knock_out(s.level.tile_position(9, 3))
	await _switch()
	assert_same(duo.active, first)
	await _frames(90)
	assert_eq(first.stun_left, 0.0)
	assert_eq(second.stun_left, 0.0)


func test_the_train_hits_a_resting_cook() -> void:
	await _start()
	var second: Player = duo.resting
	_place(second, 6, 3, EAST)
	await run_until(s, func() -> bool: return second.hits > 0, 40.0)
	assert_eq(second.hits, 1)
	assert_eq(duo.active.hits, 0)


func test_spraying_stops_at_the_switch() -> void:
	await _start()
	var first: Player = duo.active
	s.fires.stand.set_held(null)
	first.set_held(s.fires.extinguisher)
	first.input.interact_held = true
	await _frames(10)
	assert_eq(first.action, &"spray")
	await _switch()
	assert_false(first.input.keep_working)
	assert_eq(first.action, &"")
	assert_same(first.held, s.fires.extinguisher)


func test_no_switch_in_the_countdown_or_after_the_end() -> void:
	s = _create("ha_noi", [_slot()] as Array[PlayerSlot])
	duo = s.duo
	var first: Player = duo.active
	duo.active.input.press_switch()
	duo.switch_cook()
	await run_until(s, func() -> bool: return s.phase == GameSession.Phase.PLAYING, 5.0)
	await _frames(3)
	assert_same(duo.active, first)
	s.time_left = 0.01
	await _frames(2)
	assert_eq(s.phase, GameSession.Phase.DONE)
	duo.active.input.press_switch()
	duo.switch_cook()
	assert_same(duo.active, first)


func _key(code: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _button(device: int, button: JoyButton, down: bool) -> void:
	var event := InputEventJoypadButton.new()
	event.device = device
	event.button_index = button
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func test_keyboard_switches_once_per_press() -> void:
	await _start("ha_noi", -1)
	var first: Player = duo.active
	for code: Key in [KEY_Q, KEY_TAB]:
		var was: Player = duo.active
		_key(code, true)
		await _frames(5)
		assert_ne(duo.active, was, OS.get_keycode_string(code))
		_key(code, false)
		await _frames(2)
	assert_same(duo.active, first)
	# Both keys together are one switch, on the same tick or one after the other.
	_key(KEY_Q, true)
	_key(KEY_TAB, true)
	await _frames(3)
	assert_eq(duo.switches, 3)
	_key(KEY_Q, false)
	_key(KEY_TAB, false)
	_key(KEY_TAB, true)
	await _frames(3)
	_key(KEY_Q, true)
	await _frames(3)
	assert_eq(duo.switches, 4)


func test_pad_switches_once_per_press() -> void:
	await _start("ha_noi", 3)
	var first: Player = duo.active
	_button(4, JOY_BUTTON_LEFT_SHOULDER, true)
	await _frames(3)
	assert_same(duo.active, first, "another pad")
	for button: JoyButton in [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER]:
		_button(3, button, true)
		await _frames(5)
		_button(3, button, false)
		await _frames(2)
	assert_eq(duo.switches, 2)
	_button(3, JOY_BUTTON_LEFT_SHOULDER, true)
	_button(3, JOY_BUTTON_RIGHT_SHOULDER, true)
	await _frames(3)
	assert_eq(duo.switches, 3)


func test_lost_pad_and_takeover_get_both_cooks() -> void:
	await _start("ha_noi", 3)
	var slot: PlayerSlot = duo.active.slot
	slot.connected = false
	_button(3, JOY_BUTTON_LEFT_SHOULDER, true)
	await _frames(3)
	assert_eq(duo.switches, 0)
	_button(3, JOY_BUTTON_LEFT_SHOULDER, false)
	slot.device = 4
	slot.connected = true
	for i: int in 2:
		_button(4, JOY_BUTTON_LEFT_SHOULDER, true)
		await _frames(3)
		_button(4, JOY_BUTTON_LEFT_SHOULDER, false)
		await _frames(1)
		assert_eq(duo.switches, i + 1)
		assert_eq(duo.active.input.device, 4)


func test_nothing_happens_while_paused() -> void:
	await _start("ha_noi", 3)
	get_tree().paused = true
	_button(3, JOY_BUTTON_LEFT_SHOULDER, true)
	_button(3, JOY_BUTTON_LEFT_SHOULDER, false)
	for i: int in 3:
		await get_tree().physics_frame
	get_tree().paused = false
	await _frames(5)
	assert_eq(duo.switches, 0)


## Walks the active cook to the floor tile in front of a station and turns it there.
## Paths come from the director; only this person's input moves anyone.
func _walk(director: BotDirector, tile: Vector2i, stand: Vector2i) -> void:
	var cook: Player = duo.active
	var station: Station = _at(tile)
	var centre: Vector3 = s.level.tile_position(stand.x, stand.y)
	var limit: int = s.tick_count + 900
	fast(true)
	while s.tick_count < limit:
		var here: Vector2i = s.tile_at(cook.position)
		var there: bool = here == stand and cook.position.distance_to(centre) < 0.2
		if there and cook.target == station:
			break
		var to: Vector3 = station.position if there else centre
		var path: Array[Vector2i] = director.path(here, stand, cook)
		if here != stand and path.size() > 1:
			to = s.level.tile_position(path[1].x, path[1].y)
		var step := Vector2(to.x - cook.position.x, to.z - cook.position.z)
		# Gently at the end, or the cook runs past the tile for ever.
		var pace: float = 0.05 if there else clampf(step.length() * 1.5, 0.2, 1.0)
		cook.input.move = step.normalized() * (pace if here == stand else 1.0)
		await get_tree().physics_frame
	cook.input.move = Vector2.ZERO
	fast(false)
	assert_same(cook.target, station, "reached %s" % tile)


func _use(director: BotDirector, tile: Vector2i, stand: Vector2i) -> void:
	await _walk(director, tile, stand)
	duo.active.input.press_grab()
	await _frames(3)


func test_one_person_cooks_a_whole_order_with_two_cooks() -> void:
	await _start()
	# The train has its own tests.
	s.hazards = null
	var director: BotDirector = BotDirector.attach(s)
	director.detach()
	s.queue.orders.clear()
	s.queue.orders.append(Order.new("ca_phe_trung", 200.0, 99))
	# Each station with the floor tile it is used from.
	var egg_crate: Array = [Vector2i(11, 7), Vector2i(11, 6)]
	var whisk: Array = [WHISK[0], WHISK[1]]
	var cups: Array = [Vector2i(5, 7), Vector2i(5, 6)]
	var milk: Array = [Vector2i(11, 0), Vector2i(11, 1)]
	var phin: Array = [Vector2i(8, 7), Vector2i(8, 6)]
	var serve: Array = [Vector2i(13, 4), Vector2i(12, 4)]
	await _switch()
	var right: Player = duo.active
	await _use(director, egg_crate[0], egg_crate[1])
	await _use(director, whisk[0], whisk[1])
	right.input.interact_held = true
	await _frames(20)
	await _switch()
	var left: Player = duo.active
	await _use(director, cups[0], cups[1])
	assert_true(left.held is DishState, "a cup")
	await _use(director, phin[0], phin[1])
	await _use(director, milk[0], milk[1])
	await _use(director, phin[0], phin[1])
	assert_null(left.held)
	assert_true((_at(whisk[0]).held as ItemState).chopped, "whisked while nobody was there")
	# Out of the way of the other cook.
	left.input.move = Vector2(-1, 0)
	await _frames(40)
	left.input.move = Vector2.ZERO
	await _switch()
	await _use(director, whisk[0], whisk[1])
	await _use(director, phin[0], phin[1])
	await run_until(s, func() -> bool: return not (_at(phin[0]) as PhinStation).is_dripping(), 15.0)
	await _use(director, phin[0], phin[1])
	assert_eq(s.book.match_recipe("cup", (right.held as DishState).parts), "ca_phe_trung")
	await _use(director, serve[0], serve[1])
	assert_eq(s.score.served_count, 1)
	assert_eq(s.queue.in_order, 1)
	assert_gt(s.score.money, 35)
