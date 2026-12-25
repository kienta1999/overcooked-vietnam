class_name OrderQueue extends RefCounted
## Decides which orders arrive and when, and pays or expires them.

signal order_added(order: Order)
signal order_expired(order: Order)
signal order_served(order: Order, price: int, tip: int)

const EPS: float = 0.0001

var orders: Array[Order] = []
var book: RecipeBook
var interval: float = 0.0
var patience_scale: float = 1.0
var _level: LevelConfig
var _weights: Dictionary = {}
var _elapsed: float = 0.0
var _served_any: bool = false
var _rng := RandomNumberGenerator.new()
var _next_in: float = 0.0
var _started: bool = false
var _next_uid: int = 1
var _last: String = ""
var _repeat: int = 0


static func interval_for(level: LevelConfig, player_count: int) -> float:
	var scales: Array = GameData.balance().interval_scale
	return level.interval * float(scales[clampi(player_count, 1, scales.size()) - 1])


func setup(level: LevelConfig, player_count: int, rng_seed: int) -> void:
	if book == null:
		book = RecipeBook.load_default()
	orders.clear()
	interval = interval_for(level, player_count)
	patience_scale = GameData.num("solo_patience") if player_count == 1 else 1.0
	_level = level
	_weights = level.weights
	_elapsed = 0.0
	_served_any = false
	if rng_seed == 0:
		_rng.randomize()
	else:
		_rng.seed = rng_seed
	_next_in = GameData.num("first_order_at")
	_started = false
	_next_uid = 1
	_last = ""
	_repeat = 0


func tick(delta: float) -> void:
	_elapsed += delta
	var i: int = 0
	while i < orders.size():
		var o: Order = orders[i]
		o.time_left -= delta
		if o.time_left <= EPS:
			orders.remove_at(i)
			order_expired.emit(o)
		else:
			i += 1
	if _started and orders.is_empty():
		_next_in = minf(_next_in, GameData.num("empty_queue_delay"))
	_next_in -= delta
	if _next_in <= EPS and orders.size() < int(GameData.num("max_orders")):
		_add(_pick())
		_started = true
		_next_in = interval


## Pays the most urgent order for this recipe. False when nobody ordered it.
func try_serve(recipe_id: String) -> bool:
	var best: Order = null
	for o: Order in orders:
		if o.recipe_id == recipe_id and (best == null or o.time_left < best.time_left):
			best = o
	if best == null:
		return false
	orders.erase(best)
	_served_any = true
	var price: int = book.price(recipe_id)
	order_served.emit(best, price, tip_for(price, best.ratio()))
	return true


static func tip_for(price: int, ratio: float) -> int:
	if ratio > GameData.num("tip_high_at") + 0.000001:
		return floori(price * GameData.num("tip_high") + 0.000001)
	if ratio > GameData.num("tip_low_at") + 0.000001:
		return floori(price * GameData.num("tip_low") + 0.000001)
	return 0


func _add(recipe_id: String) -> void:
	_repeat = _repeat + 1 if recipe_id == _last else 1
	_last = recipe_id
	var o := Order.new(recipe_id, book.patience(recipe_id) * patience_scale, _next_uid)
	_next_uid += 1
	orders.append(o)
	order_added.emit(o)


## Fuller dishes join at their start time, and only once something has been served.
func _open() -> Array[String]:
	var out: Array[String] = []
	for id: String in _weights:
		var start: float = _level.start_of(id)
		if start <= 0.0 or (_served_any and start <= _elapsed + EPS):
			out.append(id)
	return out


func _pick() -> String:
	var open: Array[String] = _open()
	var banned: String = _last if _repeat >= 2 and open.size() > 1 else ""
	var total: float = 0.0
	for id: String in open:
		if id != banned:
			total += float(_weights[id])
	var roll: float = _rng.randf() * total
	var picked: String = ""
	for id: String in open:
		if id == banned:
			continue
		picked = id
		roll -= float(_weights[id])
		if roll < 0.0:
			break
	return picked
