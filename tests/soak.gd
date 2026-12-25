extends "res://tests/sim.gd"
## A whole level played by bots, watching for stuck or vanishing things.


func play_whole_level(level_id: String, players: int) -> void:
	var s: GameSession = make_session(level_id, players, 11)
	var director: BotDirector = BotDirector.attach(s)
	var results: Array[Dictionary] = []
	s.finished.connect(func(res: Dictionary) -> void: results.append(res))
	var wrong_counts: int = 0
	var longest_burnt: float = 0.0
	var burnt_for: Dictionary = {}
	var limit: int = int((s.level.duration + 4.0) * 60.0)
	var next_check: int = 0
	fast(true)
	while results.is_empty() and s.tick_count < limit:
		await get_tree().physics_frame
		if s.tick_count < next_check:
			continue
		next_check = s.tick_count + 60
		for vessel: String in s.level.dishes:
			if count_vessels(s, vessel) != int(s.level.dishes[vessel]):
				wrong_counts += 1
		for st: Station in s.stations:
			var item: ItemState = st.held as ItemState
			if item != null and item.heat == ItemState.Heat.BURNT:
				burnt_for[st] = float(burnt_for.get(st, 0.0)) + 1.0
				longest_burnt = maxf(longest_burnt, burnt_for[st])
			else:
				burnt_for.erase(st)
	fast(false)
	assert_eq(results.size(), 1, "level finished once")
	if results.is_empty():
		return
	var r: Dictionary = results[0]
	var hits: Array = s.players.map(func(p: Player) -> int: return p.hits)
	gut.p("%s: %s, longest stall %.1f s, hits %s, throws %d, catches %d" % [
			level_id, r, director.longest_stall, hits, s.throws, s.catches])
	assert_gte(int(r.stars), 1, "at least one star")
	assert_eq(wrong_counts, 0, "no vessel lost or duplicated")
	assert_lt(longest_burnt, 30.0, "nothing left burnt on the fire")
	assert_lt(director.longest_stall, 40.0, "no job got stuck")
	director.detach()
