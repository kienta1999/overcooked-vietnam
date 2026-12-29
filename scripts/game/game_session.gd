class_name GameSession extends Node3D
## One level being played: builds the kitchen and drives every rule in a fixed
## order each physics tick. The HUD only listens.

signal finished(result: Dictionary)
signal sfx(sfx_name: StringName, at: Vector3)
signal event_warning(event_id: StringName)
signal event_changed(event_id: StringName, active: bool)
signal countdown(n: int)

enum Phase { COUNTDOWN, PLAYING, DONE }

const COUNTDOWN_TIME: float = 3.0
const TIME_LOW_AT: float = 30.0
## On a boss level `finished` waits, so that the end can be seen.
const END_TIME: float = 2.5
## Two cooks are normally 0.7 m apart or more.
const PART_BELOW: float = 0.2
const PART_STEP: float = 0.02

var level: LevelConfig
var queue: OrderQueue
var score: ScoreKeeper
var book: RecipeBook
var events: LevelEvents
## The lane with the train or scooter, null on other levels.
var hazards: Hazards = null
## Fire and the extinguisher, null on levels without a stand.
var fires: Fires = null
var time_left: float = 0.0
## The boss of the last level, null on other levels.
var boss: Boss = null
## People at the table. Every rule that scales with the number of players uses this;
## `players` holds the cooks, two of them for one person playing a duo.
var player_count: int = 1
## The switching of one person between two cooks, null otherwise.
var duo: Duo = null
var players: Array[Player] = []
var stations: Array[Station] = []
## Thrown ingredients in the air, and those lying on the floor, oldest first.
var flying: Array[FlyingItem] = []
var loose: Array[LooseItem] = []
## Throws made and catches taken so far.
var throws: int = 0
var catches: int = 0
var phase: Phase = Phase.COUNTDOWN
var blackout: bool = false
var leak: bool = false
var tick_count: int = 0
## Clean vessels left in the stacks, -1 when endless.
var stock: Dictionary = {}
var station_grid: Dictionary = {}
var spawns: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
var wet_tiles: Dictionary = {}
var walls: StaticBody3D
var environment: Node3D
var camera: KitchenCamera
## Dirty vessels on their way back: {vessel, left}.
var returning: Array[Dictionary] = []

var _count_left: float = COUNTDOWN_TIME
var _count_shown: int = 4
var _low_said: bool = false
var _combo: int = 0
var _offset := Vector2.ZERO
var _end_left: float = 0.0
var _end_result: Dictionary = {}


static func create(level_id: String, slots: Array[PlayerSlot], rng_seed: int = 0) -> GameSession:
	var s := GameSession.new()
	s._build(level_id, slots, rng_seed)
	return s


func _build(level_id: String, slots: Array[PlayerSlot], rng_seed: int) -> void:
	name = "GameSession"
	process_mode = Node.PROCESS_MODE_PAUSABLE
	level = LevelConfig.load_level(level_id)
	book = RecipeBook.load_default()
	var count: int = clampi(slots.size(), 1, 4)
	player_count = count
	queue = OrderQueue.new()
	queue.book = book
	queue.setup(level, count, rng_seed)
	score = ScoreKeeper.new()
	score.setup(level, count)
	queue.order_added.connect(_on_order_added)
	queue.order_served.connect(_on_order_served)
	queue.order_expired.connect(_on_order_expired)
	queue.combo_changed.connect(_on_combo_changed)
	events = LevelEvents.new()
	events.setup(level.events)
	events.warning.connect(_on_event_warning)
	events.changed.connect(_on_event_changed)
	time_left = level.duration
	_offset = Vector2(level.size()) / 2.0

	environment = Visuals.environment(level)
	add_child(environment)
	walls = StaticBody3D.new()
	walls.name = "Walls"
	add_child(walls)
	LevelBuilder.build(self)
	for vessel: String in ["bowl", "plate", "cup"]:
		stock[vessel] = -1 if level.dishes.is_empty() else int(level.dishes.get(vessel, 0))
	_update_stack_labels()

	for i: int in count:
		_add_cook(slots[i], slots[i].index, slots[i].look, spawns[i])
	if count == 1 and slots[0].partner >= 0:
		_add_cook(slots[0], PlayerSlot.partner_seat(slots[0].index), slots[0].partner, spawns[1])
		duo = Duo.new()
		duo.setup(self, players[0], players[1])

	for s: Station in stations:
		if s is StandStation:
			fires = Fires.new()
			fires.setup(self, s as StandStation)

	if String(level.hazard.get("id", "")) in ["train", "scooter"]:
		hazards = Hazards.new()
		hazards.setup(self)
		add_child(hazards)

	if not level.boss.is_empty():
		boss = Boss.new()
		boss.setup(self, rng_seed)
		add_child(boss)
		queue.set_boss(boss.fight)

	camera = KitchenCamera.new()
	camera.setup(level.size(), Vector3.INF if level.boss.is_empty() else level.boss_seat())
	add_child(camera)


func _add_cook(slot: PlayerSlot, seat: int, look: int, at: Vector3) -> void:
	var input: PlayerInput = BotInput.new() if slot.device == -2 else PlayerInput.new(slot.device, slot)
	var p := Player.new()
	p.position = at
	p.setup(self, slot, input, seat, look)
	add_child(p)
	players.append(p)


func _ready() -> void:
	for p: Player in players:
		p.reset_physics_interpolation()


func _physics_process(delta: float) -> void:
	step(delta)


## Cooks standing inside each other cannot walk apart, so they are eased apart here
## until the physics can do the rest.
func _part_players() -> void:
	for i: int in players.size():
		for j: int in range(i + 1, players.size()):
			var a: Player = players[i]
			var b: Player = players[j]
			if a.stun_left > 0.0 or b.stun_left > 0.0:
				continue
			var gap := Vector3(b.position.x - a.position.x, 0.0, b.position.z - a.position.z)
			if gap.length() >= PART_BELOW:
				continue
			var away: Vector3 = gap.normalized() if gap.length() > 0.001 else Vector3.RIGHT
			for pair: Array in [[a, -away], [b, away]]:
				var to: Vector3 = (pair[0] as Player).position + (pair[1] as Vector3) * PART_STEP
				if _is_walkable(to):
					(pair[0] as Player).position = to


func _is_walkable(at: Vector3) -> bool:
	var t: Vector2i = tile_at(at)
	return LevelValidator.is_floor(level.layout[t.y][t.x])


func step(delta: float) -> void:
	if phase == Phase.DONE:
		_step_end(delta)
		return
	tick_count += 1
	if phase == Phase.COUNTDOWN:
		_step_countdown(delta)
		return
	if duo != null:
		duo.tick()
	for p: Player in players:
		p.input.update(delta)
		p.tick(delta)
	_part_players()
	if boss != null and boss.fight.won:
		_finish()
		return
	_step_flying(delta)
	events.tick(delta)
	if boss != null:
		boss.tick(delta)
	if hazards != null:
		hazards.tick(delta)
	for s: Station in stations:
		if not s.burning:
			s.tick(delta)
	if fires != null:
		fires.tick(delta)
	_step_returns(delta)
	queue.tick(delta)
	time_left = maxf(time_left - delta, 0.0)
	if not _low_said and time_left <= TIME_LOW_AT:
		_low_said = true
		sound(&"time_low", Vector3.ZERO)
	if time_left <= 0.0001:
		_finish()


func result() -> Dictionary:
	var out: Dictionary = {
		"level_id": level.id,
		"money": score.money,
		"stars": score.stars(),
		"thresholds": score.thresholds.duplicate(),
		"served": score.served_count,
		"expired": score.expired_count,
		"tips": score.tip_total,
		"in_order": queue.in_order,
		"players": player_count,
	}
	if boss != null:
		out.stars = boss.fight.stars(time_left)
		out["boss"] = {"fed": boss.fight.fed, "need": boss.fight.need, "left": time_left,
				"star_left": boss.fight.star_left(), "won": boss.fight.won}
	return out


func sound(sfx_name: StringName, at: Vector3) -> void:
	sfx.emit(sfx_name, at)


func effect(fx_name: StringName, at: Vector3) -> void:
	Visuals.fx(fx_name, self, at)


func deny(player: Player) -> void:
	sound(&"deny", player.position)
	if player.slot.device >= 0:
		PlayerManager.rumble(player.slot.device, 0.4, 0.0, 0.12)


## A cook is knocked out by a train, a scooter or the boss, and comes down at `to`.
func hit_cook(p: Player, to: Vector3) -> void:
	var lost: RefCounted = p.knock_out(to)
	# The vessel comes back dirty, so none is ever lost.
	if lost is DishState:
		dish_served((lost as DishState).vessel)
	elif lost is Extinguisher:
		fires.send_home()
	sound(&"hit", p.position)
	effect(&"poof", p.position + Vector3(0, 0.8, 0))
	if p.slot.device >= 0:
		PlayerManager.rumble(p.slot.device, 0.8, 0.8, 0.4)


func tile_at(pos: Vector3) -> Vector2i:
	return Vector2i(floori(pos.x + _offset.x), floori(pos.z + _offset.y))


func station_at(tile: Vector2i) -> Station:
	return station_grid.get(tile) as Station


func is_wet(pos: Vector3) -> bool:
	return leak and wet_tiles.has(tile_at(pos))


## A cook lets go of an ingredient.
func launch(item: ItemState, thrower: Player, dir: Vector3) -> void:
	var f := FlyingItem.new()
	f.setup(item, thrower.position, dir, thrower)
	add_child(f)
	f.reset_physics_interpolation()
	flying.append(f)
	throws += 1
	sound(&"throw", thrower.position)


## The ingredient is still in the air.
func in_flight(item: ItemState) -> bool:
	return flying.any(func(f: FlyingItem) -> bool: return f.item == item)


## Puts an ingredient on the floor; past the limit the oldest one goes.
func drop(item: ItemState, at: Vector3) -> LooseItem:
	var l := LooseItem.new()
	l.setup(item, at)
	add_child(l)
	l.reset_physics_interpolation()
	loose.append(l)
	while loose.size() > int(GameData.num("loose_max")):
		sweep(loose[0])
	return l


## An item on the floor is gone with a puff.
func sweep(l: LooseItem) -> void:
	effect(&"poof", l.position + Vector3(0, 0.15, 0))
	_forget(l)


func pick_up(player: Player, l: LooseItem) -> void:
	player.set_held(l.item)
	sound(&"grab", l.position)
	_forget(l)


func take_vessel(vessel: String) -> bool:
	var n: int = stock[vessel]
	if n == 0:
		return false
	if n > 0:
		stock[vessel] = n - 1
		_update_stack_labels()
	return true


func dish_served(vessel: String) -> void:
	if not level.dishes.is_empty():
		returning.append({"vessel": vessel, "left": GameData.num("dirty_return")})


func _step_countdown(delta: float) -> void:
	for p: Player in players:
		p.input.clear()
	var n: int = ceili(_count_left - 0.0001)
	if n != _count_shown:
		_count_shown = n
		countdown.emit(n)
		sound(&"countdown", Vector3.ZERO)
	_count_left -= delta
	if _count_left <= 0.0001:
		phase = Phase.PLAYING
		for p: Player in players:
			p.input.clear()
		countdown.emit(0)
		sound(&"go", Vector3.ZERO)


func _forget(l: LooseItem) -> void:
	loose.erase(l)
	for p: Player in players:
		if p.loose_target == l:
			p.loose_target = null
	l.queue_free()


func _step_flying(delta: float) -> void:
	var i: int = 0
	while i < flying.size():
		var f: FlyingItem = flying[i]
		var catcher: Player = _catcher(f)
		var land: Dictionary = {}
		if catcher == null:
			land = f.step(self, delta)
			catcher = _catcher(f)
		if catcher != null:
			catches += 1
			catcher.catch_item(f.item)
			sound(&"catch", catcher.position)
			ThrowArt.effect(self, &"catch", f.position)
		elif not land.is_empty():
			_land(f, land)
		else:
			i += 1
			continue
		flying.remove_at(i)
		f.queue_free()


## The nearest cook with free hands next to the flying item: never the thrower, and nobody
## at the thrower's side.
func _catcher(f: FlyingItem) -> Player:
	var out: Player = null
	var best: float = GameData.num("catch_radius") + 0.001
	var at: Vector3 = f.over()
	for p: Player in players:
		if p == f.thrower or not p.can_catch():
			continue
		if (p.position - f.from).dot(f.dir) < ThrowSolver.CATCH_AHEAD:
			continue
		var d: float = Vector2(p.position.x - at.x, p.position.z - at.z).length()
		if d <= best and (out == null or d < best):
			out = p
			best = d
	return out


func _land(f: FlyingItem, land: Dictionary) -> void:
	var at: Vector3 = land.at
	match land.kind:
		&"station":
			(land.station as Station).receive(f.item)
		&"lost":
			sound(&"splash_in", at)
			effect(&"splash", at + Vector3(0, 0.1, 0))
		_:
			drop(f.item, at)
			sound(&"land", at)
			ThrowArt.effect(self, &"land", at)


func _step_returns(delta: float) -> void:
	var i: int = 0
	while i < returning.size():
		var r: Dictionary = returning[i]
		r.left = float(r.left) - delta
		if float(r.left) > 0.0001:
			i += 1
			continue
		returning.remove_at(i)
		for s: Station in stations:
			if s is ReturnStation:
				(s as ReturnStation).push_dirty(String(r.vessel))
				break


func _finish() -> void:
	phase = Phase.DONE
	var r: Dictionary = result()
	for p: Player in players:
		p.halt()
		if int(r.stars) > 0:
			p.visual.cheer()
	sound(&"finish", Vector3.ZERO)
	if boss == null:
		finished.emit(r)
		return
	for p: Player in players:
		p.settle()
	boss.finish()
	_end_result = r
	_end_left = END_TIME


func _step_end(delta: float) -> void:
	if _end_left <= 0.0:
		return
	_end_left -= delta
	if _end_left <= 0.0001:
		_end_left = 0.0
		finished.emit(_end_result)


func _update_stack_labels() -> void:
	if level.dishes.is_empty():
		return
	for s: Station in stations:
		if s is StackStation:
			var stack: StackStation = s
			stack.update_count(int(stock[stack.vessel]))


func _on_order_added(_order: Order) -> void:
	sound(&"order_new", Vector3.ZERO)


func _on_order_served(_order: Order, price: int, tip: int) -> void:
	score.add_sale(price, tip)
	if boss != null:
		boss.fed()


func _on_combo_changed(combo: int) -> void:
	if combo >= 2 and combo > _combo:
		sound(&"combo_up", Vector3.ZERO)
	elif combo == 0 and _combo >= 2:
		sound(&"combo_lost", Vector3.ZERO)
	_combo = combo


func _on_order_expired(order: Order) -> void:
	score.add_expired(book.price(order.recipe_id))
	sound(&"order_expired", Vector3.ZERO)
	if boss != null:
		boss.angry()


func _on_event_warning(event_id: StringName) -> void:
	if event_id == &"blackout":
		sound(&"thunder", Vector3.ZERO)
	event_warning.emit(event_id)


func _on_event_changed(event_id: StringName, active: bool) -> void:
	if event_id == &"blackout":
		blackout = active
	elif event_id == &"leak":
		leak = active
	if environment.has_method(&"set_event"):
		environment.call(&"set_event", event_id, active)
	event_changed.emit(event_id, active)
