extends Node3D
## Stand-in for GameSession with the same signals and variables, for UI work and tests.

signal finished(result: Dictionary)
signal sfx(sfx_name: StringName, at: Vector3)
signal event_warning(event_id: StringName)
signal event_changed(event_id: StringName, active: bool)
signal countdown(n: int)


class FakeOrder extends RefCounted:
	var uid: int
	var recipe_id: String
	var time_left: float
	var time_total: float


class FakeQueue extends RefCounted:
	signal order_added(order: FakeOrder)
	signal order_expired(order: FakeOrder)
	signal order_served(order: FakeOrder, price: int, tip: int)
	var orders: Array[FakeOrder] = []
	var _uid := 0

	func add(recipe_id: String, total: float = 90.0, left: float = -1.0) -> FakeOrder:
		var o := FakeOrder.new()
		_uid += 1
		o.uid = _uid
		o.recipe_id = recipe_id
		o.time_total = total
		o.time_left = total if left < 0.0 else left
		orders.append(o)
		order_added.emit(o)
		return o

	func serve(index: int, price: int, tip: int) -> void:
		var o := orders[index]
		orders.remove_at(index)
		order_served.emit(o, price, tip)

	func expire(index: int) -> void:
		var o := orders[index]
		orders.remove_at(index)
		order_expired.emit(o)


class FakeScore extends RefCounted:
	var money := 0
	var served_count := 0
	var expired_count := 0
	var tip_total := 0


class FakeHolder extends Node3D:
	var code := ""
	var held: RefCounted


class FakeItem extends RefCounted:
	var k: String
	func _init(p_key: String) -> void:
		k = p_key
	func key() -> String:
		return k


class FakeDish extends RefCounted:
	var vessel := "bowl"
	var parts: Array[String] = []
	var dirty := false


var level: LevelConfig
var queue := FakeQueue.new()
var score := FakeScore.new()
var time_left := 180.0
var players: Array = []
var stations: Array = []
var slots: Array[PlayerSlot] = []
var ticks := 0


static func create(level_id: String, p_slots: Array[PlayerSlot], _rng_seed: int = 0) -> Node3D:
	var s: Node3D = (load("res://tests/fakes/fake_session.gd") as GDScript).new()
	s.level = LevelConfig.load_level(level_id)
	s.time_left = s.level.duration
	s.slots = p_slots
	return s


func _ready() -> void:
	add_child(Visuals.environment(level))
	var size := level.size()
	for row in size.y:
		for col in size.x:
			var code := level.layout[row][col]
			if code in ".~1234":
				continue
			var holder := FakeHolder.new()
			holder.code = code
			holder.position = level.tile_position(col, row)
			holder.add_child(Visuals.station(code if code != "#" else "T"))
			add_child(holder)
			stations.append(holder)
	for slot: PlayerSlot in slots:
		var holder := FakeHolder.new()
		var character := Visuals.character(slot.index)
		holder.position = Vector3(-2.0 + slot.index * 1.4, 0, 0.6)
		holder.add_child(character)
		add_child(holder)
		players.append(holder)
	var camera := Camera3D.new()
	camera.fov = 40.0
	camera.position = Vector3(0, size.x * 0.85 + 1.0, size.x * 0.6 + 1.0)
	camera.rotation_degrees = Vector3(-55, 0, 0)
	add_child(camera)
	camera.make_current()


func _physics_process(delta: float) -> void:
	ticks += 1
	time_left = maxf(time_left - delta, 0.0)
	for o: FakeOrder in queue.orders:
		o.time_left = maxf(o.time_left - delta, 0.0)


func result(stars: int = 2) -> Dictionary:
	return {"level_id": level.id, "money": 245, "stars": stars, "thresholds": [120, 210, 330], "served": 5,
		"expired": 1, "tips": 36, "players": maxi(slots.size(), 1)}


func finish(stars: int = 2) -> void:
	finished.emit(result(stars))
