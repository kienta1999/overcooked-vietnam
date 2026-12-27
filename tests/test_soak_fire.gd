extends "res://tests/sim.gd"
## Whole levels played by bots while a heater is set on fire every 40 s. Bots never forget
## food on their own, so the test lights the fires for them.

const EVERY: float = 40.0
## Longest a kitchen may keep burning.
const OUT_WITHIN: float = 45.0


func _play(level_id: String, players: int) -> void:
	var s: GameSession = make_session(level_id, players, 11)
	var director: BotDirector = BotDirector.attach(s)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var heaters: Array = s.stations.filter(func(st: Station) -> bool: return st is HeaterStation)
	var limit: int = int((s.level.duration + 4.0) * 60.0)
	var next_check: int = 0
	var next_fire: int = int((GameSession.COUNTDOWN_TIME + 10.0) * 60.0)
	var lit: int = 0
	var burning_for: float = 0.0
	var longest_fire: float = 0.0
	var most: int = 0
	var wrong_counts: int = 0
	fast(true)
	while s.phase != GameSession.Phase.DONE and s.tick_count < limit:
		await get_tree().physics_frame
		# Not so late that the level ends before the bots had their time.
		if s.tick_count >= next_fire and s.time_left > OUT_WITHIN:
			next_fire += int(EVERY * 60.0)
			s.fires.ignite(heaters[rng.randi() % heaters.size()])
			lit += 1
		most = maxi(most, s.fires.count())
		if s.tick_count < next_check:
			continue
		next_check = s.tick_count + 30
		burning_for = burning_for + 0.5 if s.fires.count() > 0 else 0.0
		longest_fire = maxf(longest_fire, burning_for)
		for vessel: String in s.level.dishes:
			if count_vessels(s, vessel) != int(s.level.dishes[vessel]):
				wrong_counts += 1
	fast(false)
	var r: Dictionary = s.result()
	gut.p("%s x%d: money %d stars %d, %d fires lit, %d at once, longest burning %.1f s, longest stall %.1f s" % [
			level_id, players, r.money, r.stars, lit, most, longest_fire, director.longest_stall])
	assert_eq(s.phase, GameSession.Phase.DONE, "level finished")
	assert_gt(lit, 2)
	assert_lt(longest_fire, OUT_WITHIN, "every fire is put out in time")
	assert_eq(s.fires.count(), 0)
	assert_eq(wrong_counts, 0, "no vessel lost or duplicated")
	if players == 4:
		assert_gte(int(r.stars), 1, "at least one star")
	assert_lt(director.longest_stall, 40.0, "no job got stuck")
	director.detach()


func test_one_bot_on_xe_banh_mi() -> void:
	await _play("xe_banh_mi", 1)


func test_four_bots_on_xe_banh_mi() -> void:
	await _play("xe_banh_mi", 4)


func test_one_bot_on_mua_mua() -> void:
	await _play("mua_mua", 1)


func test_four_bots_on_mua_mua() -> void:
	await _play("mua_mua", 4)


func test_one_bot_on_ha_noi() -> void:
	await _play("ha_noi", 1)


func test_four_bots_on_ha_noi() -> void:
	await _play("ha_noi", 4)


func test_one_bot_on_hoi_an() -> void:
	await _play("hoi_an", 1)


func test_four_bots_on_hoi_an() -> void:
	await _play("hoi_an", 4)


func test_one_bot_on_sai_gon() -> void:
	await _play("sai_gon", 1)


func test_four_bots_on_sai_gon() -> void:
	await _play("sai_gon", 4)
