extends "res://tests/sim.gd"
## Movement, countdown, events and pause in a running session.


func _playing(level_id: String, players: int) -> GameSession:
	var s: GameSession = make_session(level_id, players)
	await run_until(s, func() -> bool: return s.phase == GameSession.Phase.PLAYING, 5.0)
	return s


func _place(p: Player, at: Vector3, facing: Vector3) -> void:
	p.position = at
	p.facing = facing
	p.reset_physics_interpolation()


func test_countdown_locks_input() -> void:
	var s: GameSession = make_session("pho_sang", 1)
	watch_signals(s)
	var start: Vector3 = s.players[0].position
	var pad: PlayerInput = s.players[0].input
	for i: int in 120:
		pad.move = Vector2(1, 0)
		await get_tree().physics_frame
	assert_eq(s.players[0].position, start)
	assert_eq(s.time_left, s.level.duration)
	await run_until(s, func() -> bool: return s.phase == GameSession.Phase.PLAYING, 5.0)
	assert_signal_emit_count(s, "countdown", 4)
	assert_eq(get_signal_parameters(s, "countdown"), [0])


func test_move_dash_and_walls() -> void:
	var s: GameSession = await _playing("pho_sang", 1)
	var p: Player = s.players[0]
	p.input.move = Vector2(-1, 0)
	await run_until(s, func() -> bool: return false, 2.0)
	var half: float = s.level.size().x / 2.0
	assert_between(p.position.x, -half + 1.0, -half + 1.4, "stops against the left stations")
	p.input.move = Vector2.ZERO
	_place(p, s.level.tile_position(2, 1), Vector3(1, 0, 0))
	var x: float = p.position.x
	p.input.press_dash()
	await run_until(s, func() -> bool: return false, 0.15)
	assert_between(p.position.x - x, 1.4, 2.2, "12 m/s for 0.15 s")


func test_dash_bumps_the_other_cook() -> void:
	var s: GameSession = await _playing("pho_sang", 2)
	_place(s.players[0], s.level.tile_position(2, 5), Vector3(1, 0, 0))
	_place(s.players[1], s.level.tile_position(3, 5), Vector3(0, 0, 1))
	var x: float = s.players[1].position.x
	s.players[0].input.press_dash()
	await run_until(s, func() -> bool: return false, 0.5)
	assert_gt(s.players[1].position.x, x + 0.15)


func test_wet_floor_slows_acceleration() -> void:
	var s: GameSession = await _playing("mua_mua", 1)
	var p: Player = s.players[0]
	var wet: Vector3 = s.level.tile_position(5, 2)
	var gained: Array[float] = []
	for leaking: bool in [false, true]:
		s.leak = leaking
		_place(p, wet, Vector3(1, 0, 0))
		p.halt()
		p.input.move = Vector2(1, 0)
		for i: int in 6:
			s.step(1.0 / 60.0)
		gained.append(p.velocity.x)
		p.input.move = Vector2.ZERO
	assert_almost_eq(gained[0], 4.0, 0.3)
	assert_almost_eq(gained[1], 0.8, 0.2)


func test_two_players_cannot_duplicate_or_lose() -> void:
	var s: GameSession = await _playing("pho_sang", 2)
	var counter: Station = null
	for st: Station in s.stations:
		if st.code == "T" and st.tile == Vector2i(4, 3):
			counter = st
	var item := ItemState.new(&"hanh")
	counter.set_held(item)
	_place(s.players[0], counter.position + Vector3(0, 0, -0.9), Vector3(0, 0, 1))
	_place(s.players[1], counter.position + Vector3(0, 0, 0.9), Vector3(0, 0, -1))
	for p: Player in s.players:
		p.input.press_grab()
	s.step(1.0 / 60.0)
	assert_eq(s.players[0].held, item)
	assert_null(s.players[1].held)
	assert_null(counter.held)
	# Both put down at once: one succeeds, the other keeps theirs.
	s.players[1].set_held(ItemState.new(&"cha"))
	for p: Player in s.players:
		p.input.press_grab()
	s.step(1.0 / 60.0)
	assert_eq(counter.held, item)
	assert_eq((s.players[1].held as ItemState).id, &"cha")


func test_events_follow_the_timetable() -> void:
	var events := LevelEvents.new()
	events.setup(LevelConfig.load_level("mua_mua").events)
	var log_: Array[String] = []
	var clock: Array[int] = [0]
	events.warning.connect(func(id: StringName) -> void: log_.append("warn %s %d" % [id, clock[0]]))
	events.changed.connect(func(id: StringName, on: bool) -> void: log_.append("%s %s %d" % [id, on, clock[0]]))
	for i: int in 70 * 60:
		clock[0] = roundi((i + 1) / 60.0)
		events.tick(1.0 / 60.0)
	assert_eq(log_, [
		"warn leak 38", "leak true 40", "leak false 55",
		"warn blackout 58", "blackout true 60", "blackout false 68",
	] as Array[String])


func test_pause_freezes_the_kitchen() -> void:
	var s: GameSession = await _playing("pho_sang", 1)
	var before: int = s.tick_count
	get_tree().paused = true
	for i: int in 10:
		await get_tree().physics_frame
	var during: int = s.tick_count
	get_tree().paused = false
	assert_eq(during, before)


func test_keyboard_and_deadzone() -> void:
	var pad := PlayerInput.new(-1)
	add_child_autofree(pad)
	for code: Key in [KEY_J, KEY_SPACE, KEY_L, KEY_SHIFT]:
		var ev := InputEventKey.new()
		ev.physical_keycode = code
		ev.pressed = true
		pad._input(ev)
	assert_true(pad.consume_grab())
	assert_true(pad.consume_grab())
	assert_false(pad.consume_grab())
	assert_true(pad.consume_dash())
	var joy := PlayerInput.new(2)
	add_child_autofree(joy)
	var button := InputEventJoypadButton.new()
	button.button_index = JOY_BUTTON_A
	button.pressed = true
	button.device = 1
	joy._input(button)
	assert_false(joy.consume_grab(), "another pad")
	button.device = 2
	joy._input(button)
	assert_true(joy.consume_grab())
	assert_eq(PlayerInput.apply_deadzone(Vector2(0.19, 0)), Vector2.ZERO)
	assert_almost_eq(PlayerInput.apply_deadzone(Vector2(0.6, 0)).x, 0.5, 0.001)
	assert_almost_eq(PlayerInput.apply_deadzone(Vector2(1, 1)).length(), 1.0, 0.001)


func test_camera_fits_every_level() -> void:
	for id: String in LevelConfig.all_ids():
		var size: Vector2i = LevelConfig.load_level(id).size()
		for aspect: float in [16.0 / 9.0, 16.0 / 10.0]:
			var cam := Camera3D.new()
			add_child_autofree(cam)
			cam.fov = KitchenCamera.FOV_DEG
			cam.rotation_degrees.x = -KitchenCamera.PITCH_DEG
			cam.position = KitchenCamera.solve(size, aspect)
			var tan_v: float = tan(deg_to_rad(cam.fov) / 2.0)
			for x: float in [-size.x / 2.0, size.x / 2.0]:
				for z: float in [-size.y / 2.0, size.y / 2.0]:
					var local: Vector3 = cam.transform.affine_inverse() * Vector3(x, 0.9, z)
					var nx: float = local.x / (-local.z * tan_v * aspect)
					var ny: float = local.y / (-local.z * tan_v)
					assert_between(nx, -1.0, 1.0, "%s x" % id)
					assert_between(ny, -1.0, 0.63, "%s leaves room for tickets" % id)


func test_replacement_pad_takes_over_the_seat() -> void:
	var seat := PlayerSlot.new(1, 0)
	var pad := PlayerInput.new(seat.device, seat)
	add_child_autofree(pad)
	seat.device = 3
	var button := InputEventJoypadButton.new()
	button.button_index = JOY_BUTTON_A
	button.pressed = true
	button.device = 3
	pad._input(button)
	assert_true(pad.consume_grab())
	seat.connected = false
	pad.move = Vector2.ONE
	pad.update(1.0 / 60.0)
	assert_eq(pad.move, Vector2.ZERO, "a lost pad stops the cook")


func test_combo_money_result_and_sounds() -> void:
	var s: GameSession = await _playing("pho_sang", 2)
	var sounds: Array[StringName] = []
	s.sfx.connect(func(id: StringName, _at: Vector3) -> void:
		if String(id).begins_with("combo"):
			sounds.append(id))
	s.queue.orders.clear()
	for i: int in 7:
		s.queue.orders.append(Order.new("pho_khong" if i < 6 else "pho_bo", 100.0, 100 + i))
	for i: int in 5:
		assert_true(s.queue.try_serve("pho_khong"))
	assert_eq(sounds, [&"combo_up", &"combo_up", &"combo_up"] as Array[StringName], "at 2, 3 and 4")
	assert_true(s.queue.try_serve("pho_bo"))
	assert_eq(sounds.back(), &"combo_lost")
	assert_eq(sounds.size(), 4)
	# Tips of 6 at x1..x4 and x4, then the plain tip of the dish out of order.
	var tips: int = 6 + 12 + 18 + 24 + 24 + OrderQueue.tip_for(s.book.price("pho_bo"), 1.0)
	assert_eq(s.score.tip_total, tips)
	assert_eq(s.score.money, 5 * 30 + s.book.price("pho_bo") + tips)
	assert_eq(s.result().tips, tips)
	assert_eq(s.result().in_order, 5)
	# A run of one is nothing to mourn.
	s.queue.orders.append(Order.new("pho_khong", 100.0, 200))
	s.queue.try_serve("pho_khong")
	s.queue.orders.append(Order.new("pho_khong", 0.001, 201))
	s.queue.tick(0.1)
	assert_eq(sounds.size(), 4)


func test_bots_take_the_oldest_order_unless_one_is_about_to_go() -> void:
	var s: GameSession = await _playing("pho_sang", 1)
	var director: BotDirector = BotDirector.attach(s)
	director.detach()
	s.queue.orders.clear()
	for i: int in 3:
		s.queue.orders.append(Order.new("pho_khong", 100.0, i + 1))
	s.queue.orders[1].time_left = 40.0
	assert_eq(director._new_job().order_uid, 1)
	s.queue.orders[1].time_left = 34.0
	assert_eq(director._new_job().order_uid, 2)
	s.queue.orders[2].time_left = 20.0
	assert_eq(director._new_job().order_uid, 3, "the most urgent of those")
