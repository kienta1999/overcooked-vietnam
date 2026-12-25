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

var level: LevelConfig
var queue: OrderQueue
var score: ScoreKeeper
var book: RecipeBook
var events: LevelEvents
## The lane with the train or scooter, null on other levels.
var hazards: Hazards = null
var time_left: float = 0.0
var players: Array[Player] = []
var stations: Array[Station] = []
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
var _offset := Vector2.ZERO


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
	queue = OrderQueue.new()
	queue.book = book
	queue.setup(level, count, rng_seed)
	score = ScoreKeeper.new()
	score.setup(level, count)
	queue.order_added.connect(_on_order_added)
	queue.order_served.connect(_on_order_served)
	queue.order_expired.connect(_on_order_expired)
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
		var slot: PlayerSlot = slots[i]
		var input: PlayerInput = BotInput.new() if slot.device == -2 else PlayerInput.new(slot.device, slot)
		var p := Player.new()
		p.position = spawns[i]
		p.setup(self, slot, input)
		add_child(p)
		players.append(p)

	if String(level.hazard.get("id", "")) in ["train", "scooter"]:
		hazards = Hazards.new()
		hazards.setup(self)
		add_child(hazards)

	camera = KitchenCamera.new()
	camera.setup(level.size())
	add_child(camera)


func _ready() -> void:
	for p: Player in players:
		p.reset_physics_interpolation()


func _physics_process(delta: float) -> void:
	step(delta)


func step(delta: float) -> void:
	if phase == Phase.DONE:
		return
	tick_count += 1
	if phase == Phase.COUNTDOWN:
		_step_countdown(delta)
		return
	for p: Player in players:
		p.input.update(delta)
		p.tick(delta)
	events.tick(delta)
	if hazards != null:
		hazards.tick(delta)
	for s: Station in stations:
		s.tick(delta)
	_step_returns(delta)
	queue.tick(delta)
	time_left = maxf(time_left - delta, 0.0)
	if not _low_said and time_left <= TIME_LOW_AT:
		_low_said = true
		sound(&"time_low", Vector3.ZERO)
	if time_left <= 0.0001:
		_finish()


func result() -> Dictionary:
	return {
		"level_id": level.id,
		"money": score.money,
		"stars": score.stars(),
		"thresholds": score.thresholds.duplicate(),
		"served": score.served_count,
		"expired": score.expired_count,
		"tips": score.tip_total,
		"players": players.size(),
	}


func sound(sfx_name: StringName, at: Vector3) -> void:
	sfx.emit(sfx_name, at)


func effect(fx_name: StringName, at: Vector3) -> void:
	Visuals.fx(fx_name, self, at)


func deny(player: Player) -> void:
	sound(&"deny", player.position)
	if player.slot.device >= 0:
		PlayerManager.rumble(player.slot.device, 0.4, 0.0, 0.12)


func tile_at(pos: Vector3) -> Vector2i:
	return Vector2i(floori(pos.x + _offset.x), floori(pos.z + _offset.y))


func station_at(tile: Vector2i) -> Station:
	return station_grid.get(tile) as Station


func is_wet(pos: Vector3) -> bool:
	return leak and wet_tiles.has(tile_at(pos))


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
	finished.emit(r)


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


func _on_order_expired(order: Order) -> void:
	score.add_expired(book.price(order.recipe_id))
	sound(&"order_expired", Vector3.ZERO)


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
