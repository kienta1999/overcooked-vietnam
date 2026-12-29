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
	signal combo_changed(combo: int)
	const COMBO_MAX := 4
	var combo := 0
	var in_order := 0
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

	func multiplier() -> int:
		return clampi(combo, 1, COMBO_MAX)

	## `tip` is what gets paid, already multiplied.
	func serve(index: int, price: int, tip: int) -> void:
		var o := orders[index]
		orders.remove_at(index)
		var before := combo
		combo = mini(combo + 1, COMBO_MAX) if index == 0 else 0
		if index == 0:
			in_order += 1
		order_served.emit(o, price, tip)
		if combo != before:
			combo_changed.emit(combo)

	func expire(index: int) -> void:
		var o := orders[index]
		orders.remove_at(index)
		var before := combo
		combo = 0
		order_expired.emit(o)
		if combo != before:
			combo_changed.emit(combo)


class FakeScore extends RefCounted:
	var money := 0
	var served_count := 0
	var expired_count := 0
	var tip_total := 0


class FakeHolder extends Node3D:
	var code := ""
	var held: RefCounted
	var slot: PlayerSlot


class FakeDuo extends RefCounted:
	signal switched(active: Node3D)
	var active: FakeHolder
	var resting: FakeHolder
	var switches := 0

	func switch_cook() -> void:
		var was := active
		active = resting
		resting = was
		switches += 1
		switched.emit(active)


## The part of the boss the interface reads: `session.boss.fight`.
class FakeFight extends RefCounted:
	var need := 1
	var fed := 0
	var course := 0
	var starts: Array[int] = [0]
	var won := false


class FakeBoss extends RefCounted:
	var fight := FakeFight.new()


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
## Only with one person who has two cooks, as in the game.
var duo: FakeDuo
var slots: Array[PlayerSlot] = []
var ticks := 0
## Only on a boss level, as in the game.
var boss: FakeBoss


static func create(level_id: String, p_slots: Array[PlayerSlot], _rng_seed: int = 0) -> Node3D:
	var s: Node3D = (load("res://tests/fakes/fake_session.gd") as GDScript).new()
	s.level = LevelConfig.load_level(level_id)
	s.time_left = s.level.duration
	s.slots = p_slots
	if p_slots.size() == 1 and p_slots[0].partner >= 0:
		s.duo = FakeDuo.new()
	if not s.level.boss.is_empty():
		s._stage_boss(maxi(p_slots.size(), 1))
	return s


func _stage_boss(count: int) -> void:
	boss = FakeBoss.new()
	var fight := boss.fight
	fight.need = int((level.boss.need as Array)[count - 1])
	var share := 0.0
	fight.starts.clear()
	for course: Dictionary in level.boss.courses:
		fight.starts.append(roundi(share * fight.need))
		share += float(course.share)


## Moves the staged fight on: dishes fed, and with them the course and the win.
func feed(fed: int) -> void:
	var fight := boss.fight
	fight.fed = mini(fed, fight.need)
	fight.won = fight.fed >= fight.need
	for i in fight.starts.size():
		if fight.fed >= fight.starts[i]:
			fight.course = i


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
		_add_cook(slot, slot.look, slot.index)
	if duo != null:
		_add_cook(slots[0], slots[0].partner, 1)
		duo.active = players[0]
		duo.resting = players[1]
	var camera := Camera3D.new()
	camera.fov = 40.0
	camera.position = Vector3(0, size.x * 0.85 + 1.0, size.x * 0.6 + 1.0)
	camera.rotation_degrees = Vector3(-55, 0, 0)
	add_child(camera)
	camera.make_current()


func _add_cook(slot: PlayerSlot, look: int, seat: int) -> void:
	var holder := FakeHolder.new()
	holder.slot = slot
	holder.position = Vector3(-2.0 + players.size() * 1.4, 0, 0.6)
	holder.add_child(Visuals.character(look, seat))
	add_child(holder)
	players.append(holder)


func _physics_process(delta: float) -> void:
	ticks += 1
	time_left = maxf(time_left - delta, 0.0)
	for o: FakeOrder in queue.orders:
		o.time_left = maxf(o.time_left - delta, 0.0)


func result(stars: int = 2) -> Dictionary:
	var out := {"level_id": level.id, "money": 245, "stars": stars, "thresholds": [120, 210, 330], "served": 5,
		"expired": 1, "tips": 36, "players": maxi(slots.size(), 1), "in_order": queue.in_order}
	if boss != null:
		# won with any time left is one star; none means the clock ran out first
		var left: Array = level.boss.star_left[maxi(slots.size(), 1) - 1]
		out.thresholds = left.duplicate()
		out["boss"] = {"fed": boss.fight.need if stars > 0 else boss.fight.fed, "need": boss.fight.need,
			"left": float([0.0, 4.0, 31.6, 62.0][stars]), "star_left": left.duplicate(), "won": stars > 0}
	return out


func finish(stars: int = 2) -> void:
	finished.emit(result(stars))
