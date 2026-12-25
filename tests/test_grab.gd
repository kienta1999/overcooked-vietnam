extends "res://tests/sim.gd"
## The grab table of the plan, one row at a time, on real stations.

var s: GameSession
var p: Player


func before_each() -> void:
	s = make_session("mua_mua", 2)
	p = s.players[0]


func _station(code: String, nth: int = 0) -> Station:
	for st: Station in s.stations:
		if st.code == code:
			if nth == 0:
				return st
			nth -= 1
	return null


func _item(key: String) -> ItemState:
	return ItemState.from_key(key)


func _dish(vessel: String, parts: Array = []) -> DishState:
	var d := DishState.new(vessel)
	d.parts.assign(parts)
	return d


func test_take_and_put() -> void:
	var counter: Station = _station("T")
	assert_false(counter.on_grab(p), "empty hands, empty counter")
	assert_true(_station("a").on_grab(p))
	assert_eq((p.held as ItemState).key(), "banh_pho:whole:raw")
	assert_false(_station("a").on_grab(p), "crate with full hands")
	assert_true(counter.on_grab(p))
	assert_null(p.held)
	assert_true(counter.on_grab(p))
	assert_not_null(p.held)
	assert_null(counter.held)


func test_item_into_vessel_and_vessel_scoops_item() -> void:
	var counter: Station = _station("T")
	counter.set_held(_dish("bowl"))
	p.set_held(_item("hanh:chopped:raw"))
	assert_true(counter.on_grab(p))
	assert_null(p.held)
	assert_eq((counter.held as DishState).parts, ["hanh:chopped:raw"] as Array[String])
	var other: Station = _station("T", 1)
	other.set_held(_item("thit_bo:chopped:raw"))
	p.set_held(_dish("bowl"))
	assert_true(other.on_grab(p))
	assert_null(other.held)
	assert_eq((p.held as DishState).parts.size(), 1)
	other.set_held(_item("thit_bo:whole:raw"))
	assert_false(other.on_grab(p), "invalid part")


func test_heaters_and_broth() -> void:
	var pot: HeaterStation = _station("P") as HeaterStation
	p.set_held(_item("banh_mi:whole:raw"))
	assert_false(pot.on_grab(p), "bread is grilled, not boiled")
	p.set_held(_item("banh_pho:whole:raw"))
	assert_true(pot.on_grab(p))
	p.set_held(_dish("bowl"))
	assert_false(pot.on_grab(p), "not cooked yet")
	for i: int in 8 * 60:
		pot.tick(1.0 / 60.0)
	assert_eq((pot.held as ItemState).heat, ItemState.Heat.COOKED)
	assert_true(pot.on_grab(p))
	assert_null(pot.held)
	assert_eq(pot.progress(), -1.0)
	assert_true(_station("F").on_grab(p))
	assert_false(_station("H").on_grab(p), "second broth")
	p.set_held(null)
	assert_false(_station("F").on_grab(p), "no bowl")


func test_blackout_freezes_heaters() -> void:
	var pot: HeaterStation = _station("P") as HeaterStation
	var oven: HeaterStation = _station("G") as HeaterStation
	pot.set_held(_item("banh_pho:whole:raw"))
	oven.set_held(_item("banh_mi:whole:raw"))
	s.blackout = true
	for i: int in 600:
		pot.tick(1.0 / 60.0)
		oven.tick(1.0 / 60.0)
	assert_eq((pot.held as ItemState).cook_elapsed, 0.0)
	assert_eq((oven.held as ItemState).cook_elapsed, 0.0)
	s.blackout = false
	for i: int in 360:
		oven.tick(1.0 / 60.0)
	assert_eq((oven.held as ItemState).heat, ItemState.Heat.COOKED)


func test_phin() -> void:
	var phin: PhinStation = _station("K") as PhinStation
	p.set_held(_dish("bowl"))
	assert_false(phin.on_grab(p))
	p.set_held(_dish("cup"))
	assert_true(phin.on_grab(p))
	for i: int in 10 * 60:
		phin.tick(1.0 / 60.0)
	assert_eq((phin.held as DishState).parts, ["ca_phe"] as Array[String])
	assert_true(phin.on_grab(p), "take it back")
	assert_false(phin.on_grab(p), "already has coffee")


func test_roll_table() -> void:
	var mat: RollStation = _station("R") as RollStation
	for key: String in ["banh_trang:whole:raw", "rau:whole:raw"]:
		p.set_held(_item(key))
		assert_true(mat.on_grab(p))
	assert_true(mat.on_grab(p), "empty hands take back the last part")
	assert_eq((p.held as ItemState).key(), "rau:whole:raw")
	assert_true(mat.on_grab(p))
	for key: String in ["tom:whole:cooked", "bun:whole:cooked"]:
		p.set_held(_item(key))
		assert_true(mat.on_grab(p))
	assert_true(mat.is_ready_to_roll())
	p.set_held(_dish("plate"))
	assert_false(mat.on_grab(p), "not rolled yet")
	p.set_held(null)
	for i: int in 3 * 60 + 1:
		mat.on_interact(p, 1.0 / 60.0)
	assert_eq((mat.held as ItemState).key(), "goi_cuon")
	p.set_held(_dish("plate"))
	assert_true(mat.on_grab(p))
	assert_eq(s.book.match_recipe("plate", (p.held as DishState).parts), "goi_cuon_tom")


func test_chopping_keeps_progress() -> void:
	var board: Station = _station("C")
	p.set_held(_item("hanh:whole:raw"))
	assert_true(board.on_grab(p))
	for i: int in 60:
		assert_eq(board.on_interact(p, 1.0 / 60.0), &"chop")
	assert_almost_eq(board.progress(), 0.4, 0.01)
	assert_true(board.on_grab(p))
	assert_true(board.on_grab(p))
	assert_almost_eq(board.progress(), 0.4, 0.01)
	for i: int in 91:
		board.on_interact(p, 1.0 / 60.0)
	assert_true((board.held as ItemState).chopped)
	assert_true(board.on_grab(p))
	assert_false(board.on_grab(p), "chopped food does not go back on the board")


func test_trash() -> void:
	var bin: Station = _station("X")
	p.set_held(_item("hanh:whole:raw"))
	assert_true(bin.on_grab(p))
	assert_null(p.held)
	p.set_held(_dish("bowl", ["nuoc_pho"]))
	assert_true(bin.on_grab(p))
	assert_true((p.held as DishState).is_empty(), "vessel is kept")
	assert_false(bin.on_grab(p), "already empty")
	p.set_held(DishState.new("bowl", true))
	assert_false(bin.on_grab(p), "dirty")


func test_serve_return_and_wash() -> void:
	var window: Station = _station("V")
	var back: ReturnStation = _station("U") as ReturnStation
	p.set_held(_dish("cup", ["ca_phe", "sua_dac:whole:raw", "da:whole:raw"]))
	assert_false(window.on_grab(p), "nobody ordered")
	assert_not_null(p.held)
	s.queue.orders.append(Order.new("ca_phe_sua_da", 60.0, 99))
	s.take_vessel("cup")
	assert_true(window.on_grab(p))
	assert_null(p.held)
	assert_eq(s.score.money, 26)
	for i: int in 5 * 60 - 2:
		s._step_returns(1.0 / 60.0)
	assert_null(back.held)
	for i: int in 3:
		s._step_returns(1.0 / 60.0)
	assert_true((back.held as DishState).dirty)
	assert_eq(count_vessels(s, "cup"), 3)
	assert_true(back.on_grab(p))
	assert_false(_station("P").on_grab(p), "dirty only on counters and sink")
	assert_false(window.on_grab(p))
	var sink: Station = _station("W")
	assert_true(sink.on_grab(p))
	for i: int in 3 * 60 + 1:
		sink.on_interact(p, 1.0 / 60.0)
	assert_false((sink.held as DishState).dirty)
	assert_true(sink.on_grab(p))


func test_finite_stacks_share_stock() -> void:
	for i: int in 4:
		p.set_held(null)
		assert_true(_station("B", i % 2).on_grab(p))
	p.set_held(null)
	assert_false(_station("B").on_grab(p), "only four bowls")
	var endless: GameSession = make_session("pho_sang", 1)
	for i: int in 10:
		endless.players[0].set_held(null)
		for st: Station in endless.stations:
			if st.code == "B":
				assert_true(st.on_grab(endless.players[0]))
				break
