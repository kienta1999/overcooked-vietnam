class_name Boss extends Node3D
## The boss in the kitchen: shows the ogre and carries out what BossFight decides.

const EAT_TIME: float = 0.5
const EAT_ACT: float = 0.6
const SHOUT_TIME: float = 2.5
const END_ACT: float = 2.5

var session: GameSession
var fight := BossFight.new()
## Slams coming: {"at": Vector3, "left": float, "total": float}.
var marks: Array[Dictionary] = []

var _ogre: Node3D
var _rng := RandomNumberGenerator.new()
var _rings: Array[Node3D] = []
## Stations about to be breathed on: {"station", "node", "left"}.
var _breaths: Array[Dictionary] = []
## Banners that go away by themselves: id -> seconds left.
var _banners: Dictionary = {}
## Served dishes on their way to the mouth: {"node", "from", "time"}.
var _meals: Array[Dictionary] = []


func setup(p_session: GameSession, rng_seed: int) -> void:
	session = p_session
	name = "Boss"
	if rng_seed == 0:
		_rng.randomize()
	else:
		_rng.seed = rng_seed
	fight.setup(session.level.boss, session.player_count)
	if session.hazards != null:
		var lane: LaneHazard = session.hazards.lane
		var passes: Dictionary = session.level.hazard.get("passes", {})
		for kind: String in passes:
			fight.warnings[StringName(kind)] = float(passes[kind].warning)
			fight.lasts[StringName(kind)] = lane.pass_time(StringName(kind), passes[kind])
	fight.warned.connect(_on_warned)
	fight.struck.connect(_on_struck)
	fight.over.connect(_on_over)
	fight.course_changed.connect(_on_course)
	_ogre = BossArt.ogre()
	_ogre.position = session.level.boss_seat()
	add_child(_ogre)
	_ogre.call(&"set_course", 0)
	_ogre.call(&"set_hunger", 1.0)


func tick(delta: float) -> void:
	for i: int in marks.size():
		marks[i].left = maxf(float(marks[i].left) - delta, 0.0)
		_rings[i].call(&"set_progress", 1.0 - float(marks[i].left) / float(marks[i].total))
	for b: Dictionary in _breaths:
		b.left = maxf(float(b.left) - delta, 0.0)
		(b.node as Node3D).call(&"set_progress", 1.0 - float(b.left) / float(fight.warnings[&"breath"]))
	for id: StringName in _banners.keys():
		_banners[id] = float(_banners[id]) - delta
		if float(_banners[id]) <= BossFight.EPS:
			_banners.erase(id)
			session.event_changed.emit(id, false)
	fight.burning = 0 if session.fires == null else session.fires.count()
	fight.tick(delta, session.time_left)


## A slam is coming down within `margin` of this spot.
func danger(pos: Vector3, margin: float = 0.0) -> bool:
	for mark: Dictionary in marks:
		var at: Vector3 = mark.at
		if Vector2(pos.x - at.x, pos.z - at.z).length() <= BossFight.SLAM_RADIUS + margin:
			return true
	return false


## A served dish flies from the window into the mouth.
func swallow(dish: DishState, from: Vector3) -> void:
	var node: Node3D = Visuals.dish(dish.vessel, dish.parts.duplicate(), false)
	node.position = from
	add_child(node)
	node.reset_physics_interpolation()
	_meals.append({"node": node, "from": from, "time": 0.0})


## A dish counts.
func fed() -> void:
	fight.feed()
	_ogre.call(&"set_hunger", 1.0 - float(fight.fed) / fight.need)
	session.sound(&"ogre_eat", _ogre.position)


func angry() -> void:
	_ogre.call(&"play", &"angry", SHOUT_TIME)
	session.sound(&"ogre_angry", _ogre.position)
	_banner(&"angry")


func finish() -> void:
	_clear_marks()
	for id: StringName in _banners.keys():
		session.event_changed.emit(id, false)
	_banners.clear()
	session.events.cancel()
	_ogre.call(&"play", &"full" if fight.won else &"lost", END_ACT)
	session.sound(&"ogre_full" if fight.won else &"ogre_sad", _ogre.position)


## The meals keep flying after the level has ended.
func _physics_process(delta: float) -> void:
	for i: int in range(_meals.size() - 1, -1, -1):
		var meal: Dictionary = _meals[i]
		meal.time = float(meal.time) + delta
		var t: float = minf(float(meal.time) / EAT_TIME, 1.0)
		var node: Node3D = meal.node
		node.position = (meal.from as Vector3).lerp(_ogre.call(&"mouth") as Vector3 - position, t) + Vector3(0, sin(t * PI), 0)
		if t >= 1.0:
			node.queue_free()
			_meals.remove_at(i)
			if not fight.won:
				_ogre.call(&"play", &"eat", EAT_ACT)


func _banner(id: StringName) -> void:
	if not _banners.has(id):
		session.event_changed.emit(id, true)
	_banners[id] = SHOUT_TIME


func _on_course(course: int) -> void:
	_ogre.call(&"set_course", course)
	_ogre.call(&"play", &"roar", SHOUT_TIME)
	session.sound(&"ogre_roar", _ogre.position)
	_banner(&"course")


func _on_warned(attack: StringName) -> void:
	var seconds: float = fight.warnings[attack]
	session.sound(&"ogre_growl", _ogre.position)
	match attack:
		&"slam":
			_ogre.call(&"play", &"slam", seconds)
			_aim_slams(seconds)
			session.event_warning.emit(&"slam")
		&"breath":
			_ogre.call(&"play", &"breath", seconds)
			_aim_breath(seconds)
			session.event_warning.emit(&"breath")
		&"leak", &"blackout":
			_ogre.call(&"play", &"call", seconds)
			session.events.call_once(attack, seconds, float(fight.lasts[attack]))
		&"train", &"scooter":
			_ogre.call(&"play", &"call", seconds)
			session.hazards.call_pass(attack)


func _on_struck(attack: StringName) -> void:
	match attack:
		&"slam":
			_slam()
		&"breath":
			session.sound(&"ogre_breath", _ogre.position)
			for b: Dictionary in _breaths:
				session.fires.ignite(b.station as Station)
				(b.node as Node3D).queue_free()
			_breaths.clear()


func _on_over(attack: StringName) -> void:
	if attack == &"slam":
		session.event_changed.emit(&"slam", false)


## One spot under each of as many cooks as the course asks for, on different tiles.
func _aim_slams(seconds: float) -> void:
	var cooks: Array[Player] = []
	if session.duo != null:
		cooks.append(session.duo.active)
	else:
		cooks.assign(session.players)
	for i: int in range(cooks.size() - 1, 0, -1):
		var j: int = _rng.randi_range(0, i)
		var swap: Player = cooks[i]
		cooks[i] = cooks[j]
		cooks[j] = swap
	# Those already on the floor come last.
	var standing: Array[Player] = cooks.filter(func(p: Player) -> bool: return p.stun_left <= 0.0)
	var lying: Array[Player] = cooks.filter(func(p: Player) -> bool: return p.stun_left > 0.0)
	var taken: Array[Vector2i] = []
	for p: Player in standing + lying:
		if taken.size() >= fight.slams():
			break
		var tile: Vector2i = p.landing_tile() if p.stun_left > 0.0 else session.tile_at(p.position)
		if tile in taken:
			continue
		taken.append(tile)
		var at: Vector3 = session.level.tile_position(tile.x, tile.y)
		marks.append({"at": at, "left": seconds, "total": seconds})
		var ring: Node3D = BossArt.mark(&"slam", BossFight.SLAM_RADIUS)
		ring.position = at
		add_child(ring)
		ring.reset_physics_interpolation()
		_rings.append(ring)
		var fist: Node3D = BossArt.fist()
		fist.call(&"set_course", fight.course)
		fist.position = at
		add_child(fist)
		fist.reset_physics_interpolation()
		fist.call(&"strike", seconds)


func _slam() -> void:
	for p: Player in session.players:
		if p.can_be_hit() and danger(p.position):
			var tile: Vector2i = _landing(p)
			session.hit_cook(p, session.level.tile_position(tile.x, tile.y))
	for i: int in range(session.loose.size() - 1, -1, -1):
		if danger(session.loose[i].position):
			session.sweep(session.loose[i])
	session.sound(&"slam", marks[0].at if not marks.is_empty() else Vector3.ZERO)
	_clear_slams()
	session.event_changed.emit(&"slam", true)


## The nearest free floor tile outside every ring and off a closed lane.
func _landing(victim: Player) -> Vector2i:
	var level: LevelConfig = session.level
	var taken: Array[Vector2i] = []
	for q: Player in session.players:
		if q != victim:
			taken.append(q.landing_tile() if q.stun_left > 0.0 else session.tile_at(q.position))
	var lane_closed: bool = session.hazards != null and session.hazards.closed()
	var best := session.tile_at(victim.position)
	var best_d: float = INF
	for row: int in level.size().y:
		for col: int in level.size().x:
			var t := Vector2i(col, row)
			var at: Vector3 = level.tile_position(col, row)
			if not LevelValidator.is_floor(level.layout[row][col]) or t in taken or danger(at) \
					or (lane_closed and session.hazards.lane_tiles.has(t)):
				continue
			var d: float = at.distance_squared_to(victim.position)
			if d < best_d:
				best_d = d
				best = t
	return best


func _aim_breath(seconds: float) -> void:
	if session.fires == null:
		return
	var all: Array[Station] = session.stations.filter(func(s: Station) -> bool: return session.fires.can_ignite(s))
	var chosen: Array[Station] = []
	while chosen.size() < fight.breath_targets():
		var pool: Array[Station] = all.filter(func(s: Station) -> bool:
			return chosen.all(func(c: Station) -> bool: return maxi(absi(c.tile.x - s.tile.x), absi(c.tile.y - s.tile.y)) > 1))
		var spare: Array[Station] = pool.filter(func(s: Station) -> bool: return not (s is HeaterStation and s.held is ItemState))
		if not spare.is_empty():
			pool = spare
		if pool.is_empty():
			return
		var target: Station = pool[_rng.randi_range(0, pool.size() - 1)]
		chosen.append(target)
		var node: Node3D = BossArt.mark(&"breath", 0.5)
		node.position = target.position + Vector3(0, target.top_height(), 0)
		add_child(node)
		node.reset_physics_interpolation()
		_breaths.append({"station": target, "node": node, "left": seconds})


func _clear_slams() -> void:
	for ring: Node3D in _rings:
		ring.queue_free()
	_rings.clear()
	marks.clear()


func _clear_marks() -> void:
	_clear_slams()
	for b: Dictionary in _breaths:
		(b.node as Node3D).queue_free()
	_breaths.clear()
