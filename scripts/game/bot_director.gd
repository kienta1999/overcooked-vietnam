class_name BotDirector extends RefCounted
## Shares the waiting orders among the bots and decides, from what is actually in
## the kitchen, which station each one should use next. It only reads state; all
## changes happen through BotInput.

const STACK_CODE: Dictionary = {"bowl": "B", "plate": "D", "cup": "L"}
## Bots carry anything going less far than this.
const THROW_FROM: float = 3.0
## Room for the others to move in while an item is on its way.
const CATCH_MARGIN: float = 0.3
## An order with less of its time left than this goes before the first one.
const HURRY_BELOW: float = 0.35

var session: GameSession
var rng := RandomNumberGenerator.new()
## When set, bots only cook this recipe.
var only: String = ""
## Bots throw ingredients at far stations instead of carrying them.
var throws: bool = true
## For playtests only: a bot stands still this long after each finished step of its job.
var pause: float = 0.0
## For playtests only: false, and bots do not run from slam marks.
var dodges: bool = true
## Longest time any job went without anything changing, in seconds.
var longest_stall: float = 0.0
## Floor tiles over water, one tile wide, and the bank tiles at their ends. Bots
## take turns on them, or two meeting head on would push forever.
var bridge: Dictionary = {}
var mouths: Dictionary = {}
## The one bot fighting the fire, else null.
var firefighter: BotBrain = null
var _fire_at: Station = null
## Fire throws the usual bookkeeping off, so from the first one on the bots also tidy up
## what nobody owns any more.
var _had_fire: bool = false
var _brains: Array[BotBrain] = []
var _grid := AStarGrid2D.new()


## Gives every bot seat of the session a brain.
static func attach(p_session: GameSession) -> BotDirector:
	var d := BotDirector.new()
	d._setup(p_session)
	return d


func _setup(p_session: GameSession) -> void:
	session = p_session
	rng.seed = 7
	_grid.region = Rect2i(Vector2i.ZERO, session.level.size())
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
	_grid.update()
	for row: int in session.level.size().y:
		for col: int in session.level.size().x:
			if not LevelValidator.is_floor(session.level.layout[row][col]):
				_grid.set_point_solid(Vector2i(col, row))
	_find_bridges()
	for p: Player in session.players:
		if p.input is BotInput:
			var brain := BotBrain.new(self, p)
			_brains.append(brain)
			(p.input as BotInput).brain = brain


func _find_bridges() -> void:
	var layout: PackedStringArray = session.level.layout
	var water: Dictionary = {}
	for line: String in layout:
		for col: int in line.length():
			if line[col] == LevelValidator.WATER_CHAR:
				water[col] = true
	for row: int in layout.size():
		for col: int in water:
			if not LevelValidator.is_floor(layout[row][col]):
				continue
			bridge[Vector2i(col, row)] = true
			for side: int in [-1, 1]:
				if not water.has(col + side):
					mouths[Vector2i(col + side, row)] = true


## Another bot is on, or stepping onto, this bridge row heading the other way.
func bridge_taken(brain: BotBrain, row: int, dir: int) -> bool:
	for b: BotBrain in _brains:
		if b != brain and b.crossing == -dir and b.crossing_row == row:
			return true
	return false


func others_crossing(brain: BotBrain, dir: int, row: int) -> Array[BotBrain]:
	var out: Array[BotBrain] = []
	for b: BotBrain in _brains:
		if b != brain and b.crossing == dir and b.crossing_row == row:
			out.append(b)
	return out


## Breaks the brain <-> director references so both can be freed.
func detach() -> void:
	for b: BotBrain in _brains:
		(b.player.input as BotInput).brain = null
	_brains.clear()
	firefighter = null


func path(from: Vector2i, to: Vector2i, who: Player) -> Array[Vector2i]:
	var taken: Array[Vector2i] = []
	for p: Player in session.players:
		if p == who:
			continue
		var t: Vector2i = session.tile_at(p.position)
		if _grid.is_in_boundsv(t) and not _grid.is_point_solid(t):
			_grid.set_point_weight_scale(t, 5.0)
			taken.append(t)
	# Around a slam ring rather than through it.
	var boss: Boss = session.boss
	if boss != null and dodges and not boss.marks.is_empty():
		for row: int in session.level.size().y:
			for col: int in session.level.size().x:
				var t := Vector2i(col, row)
				if not _grid.is_point_solid(t) and boss.danger(session.level.tile_position(col, row)):
					_grid.set_point_weight_scale(t, 8.0)
					taken.append(t)
	var out: Array[Vector2i] = []
	if _grid.is_in_boundsv(from) and not _grid.is_point_solid(from):
		out = _grid.get_id_path(from, to)
	for t: Vector2i in taken:
		_grid.set_point_weight_scale(t, 1.0)
	return out


## Floor tile next to the station that is cheapest to reach.
func approach_tile(from: Vector2i, station: Station, who: Player) -> Vector2i:
	var best := Vector2i(-1, -1)
	var best_cost: float = INF
	for d: Vector2i in [Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP]:
		var t: Vector2i = station.tile + d
		if not _grid.is_in_boundsv(t) or _grid.is_point_solid(t):
			continue
		var length: int = path(from, t, who).size()
		if length == 0:
			continue
		var cost: float = length
		if session.hazards != null and session.hazards.lane_tiles.has(t):
			cost += 3.0
		if bridge.has(t) or mouths.has(t):
			cost += 3.0
		for p: Player in session.players:
			if p != who and session.tile_at(p.position) == t:
				cost += 4.0
		if cost < best_cost:
			best_cost = cost
			best = t
	return best


## Floor tile from where a burning station can be sprayed, the cheapest to reach.
func spray_tile(from: Vector2i, station: Station, who: Player) -> Vector2i:
	var best := Vector2i(-1, -1)
	var best_cost: float = INF
	for y: int in range(-1, 2):
		for x: int in range(-1, 2):
			var t: Vector2i = station.tile + Vector2i(x, y)
			if not _grid.is_in_boundsv(t) or _grid.is_point_solid(t):
				continue
			var length: int = path(from, t, who).size()
			if length == 0:
				continue
			var cost: float = length
			if session.hazards != null and session.hazards.lane_tiles.has(t):
				cost += 3.0
			if bridge.has(t) or mouths.has(t):
				cost += 3.0
			if cost < best_cost:
				best_cost = cost
				best = t
	return best


## Chooses the firefighter when something burns, and lets it go once every fire is out and
## the extinguisher is home. Only bots on their own fight fires: people do it themselves.
func _watch_fires() -> void:
	var fires: Fires = session.fires
	if fires == null:
		return
	if fires.count() > 0:
		_had_fire = true
	if firefighter != null:
		if fires.count() == 0 and fires.stand.held == fires.extinguisher:
			firefighter = null
		return
	if fires.count() == 0 or _brains.size() != session.players.size():
		return
	var home: Station = _station_of(fires.extinguisher)
	var best_cost: float = INF
	for b: BotBrain in _brains:
		var cost: float = 0.0 if home == null else b.player.position.distance_to(home.position)
		if b.player.held is Extinguisher:
			cost = -1.0
		elif b.player.held != null:
			cost += 100.0
		if b.player.stun_left > 0.0:
			cost += 50.0
		if cost < best_cost:
			best_cost = cost
			firefighter = b
	firefighter.job = null


## Put down what is in the way, fetch the extinguisher, spray the nearest fire, and when
## none is left take the extinguisher home. A third element of true means: spray at it.
func _fight(bot: Player) -> Array:
	var fires: Fires = session.fires
	if bot.held is ItemState:
		var counter: Station = _free(null, bot, "T", "")
		return _grab(counter if counter != null else _free(null, bot, "X", "", true))
	if bot.held is DishState:
		return _grab(_free(null, bot, "T", ""))
	if bot.held == null:
		return _grab(_station_of(fires.extinguisher))
	if fires.count() == 0:
		return _grab(fires.stand)
	if _fire_at == null or not _fire_at.burning:
		var best_d: float = INF
		for s: Station in fires.stations():
			var d: float = s.position.distance_squared_to(bot.position)
			if session.hazards != null and _across_lane(s.position, bot.position):
				d += 25.0
			if d < best_d:
				best_d = d
				_fire_at = s
	return [_fire_at, false, true]


## [station, hold_interact] for the bot, or [] to wait.
func next_action(brain: BotBrain, delta: float) -> Array:
	var bot: Player = brain.player
	_watch_fires()
	if brain == firefighter:
		return _fight(bot)
	var job: BotJob = brain.job
	if job != null and job.dish != null and bot.held != job.dish:
		var at: Station = _station_of(job.dish)
		if at == null:
			brain.job = null
			job = null
		elif at.burning or (at.code == "T" and job.dish.dirty):
			# The dish burnt: cook it again in another one.
			job.dish = null
	if job == null:
		job = _new_job()
		brain.job = job
		if job == null:
			return _tidy(bot)
	# Waiting for a train to pass is not being stuck.
	if not brain.waiting:
		_watch(job, bot, delta)
	_release(job, bot)
	if bot.held is ItemState:
		return _with_item(job, bot, bot.held as ItemState)
	if bot.held is DishState:
		return _with_dish(brain, job, bot, bot.held as DishState)
	return _empty_handed(job, bot)


func _watch(job: BotJob, bot: Player, delta: float) -> void:
	var now: String = Station.visual_key(bot.held)
	if job.dish != null:
		now += "|" + job.dish.key()
	for id: StringName in job.items:
		var item: ItemState = job.items[id]
		now += "|%s%d%d" % [item.key(), roundi(item.chop_progress * 4.0), roundi(item.cook_elapsed)]
	if now != job.signature:
		job.signature = now
		job.idle_time = 0.0
		return
	job.idle_time += delta
	longest_stall = maxf(longest_stall, job.idle_time)


func _new_job() -> BotJob:
	var busy: Dictionary = {}
	for b: BotBrain in _brains:
		if b.job != null:
			busy[b.job.order_uid] = true
	# The oldest free order, for the tip, unless one is about to be lost.
	var picked: Order = null
	var hurry: Order = null
	for o: Order in session.queue.orders:
		if busy.has(o.uid) or (only != "" and o.recipe_id != only):
			continue
		if picked == null:
			picked = o
		if o.ratio() < HURRY_BELOW and (hurry == null or o.time_left < hurry.time_left):
			hurry = o
	if hurry != null:
		picked = hurry
	if picked == null:
		return null
	var job := BotJob.new()
	job.recipe_id = picked.recipe_id
	job.order_uid = picked.uid
	job.vessel = session.book.vessel_of(picked.recipe_id)
	job.parts = session.book.parts_of(picked.recipe_id)
	for part: String in job.parts:
		if session.book.is_roll(part):
			job.roll_id = part
			job.roll_parts = session.book.parts_of(part)
	# A finished or half finished dish left on a counter may serve this order: take the fullest.
	for s: Station in session.stations:
		var dish: DishState = s.held as DishState
		if s.code == "T" and not s.burning and dish != null and not dish.dirty and dish.vessel == job.vessel and not _owned(dish) and _fits(job, dish):
			if job.dish == null or dish.parts.size() > job.dish.parts.size():
				job.dish = dish
	return job


## Nothing ordered: do not hold anything in the way.
func _tidy(bot: Player) -> Array:
	if bot.held is ItemState:
		return _grab(_free(null, bot, "X", "", true))
	if bot.held is DishState:
		return _grab(_free(null, bot, "W" if (bot.held as DishState).dirty else "T", ""))
	return _grab(_abandoned())


func _with_item(job: BotJob, bot: Player, item: ItemState) -> Array:
	if not job.items.has(item.id):
		job.items[item.id] = item
	# A second one, caught or picked off the floor while the job's own is still around.
	var spare: bool = job.items[item.id] != item
	var wanted: String = "" if spare else _wanted_key(job, item.id)
	if item.heat == ItemState.Heat.BURNT or wanted == "":
		if not spare:
			job.items.erase(item.id)
		return _grab(_free(job, bot, "X", "", true))
	var target: ItemState = ItemState.from_key(wanted)
	# Heat first: something to be cooked and chopped boils while other work goes on.
	if target.heat == ItemState.Heat.COOKED and item.heat == ItemState.Heat.RAW:
		return _grab(_claim(job, bot, "heat_%s" % item.id, GameData.heater_code(item.id)))
	if target.chopped and not item.chopped:
		return _grab(_claim(job, bot, "chop_%s" % item.id, GameData.PREPS[GameData.prep_kind(item.id)]))
	if job.roll_parts.has(wanted):
		return _grab(_claim(job, bot, "roll", "R"))
	var holder: Station = null if job.dish == null else _station_of(job.dish)
	if holder == null or not session.book.can_add(job.vessel, job.dish.parts, wanted):
		job.items.erase(item.id)
		return _grab(_free(job, bot, "X", "", true))
	return _grab(holder)


func _with_dish(brain: BotBrain, job: BotJob, bot: Player, dish: DishState) -> Array:
	if dish.dirty:
		var sink: Station = _claim(job, bot, "sink", "W")
		if sink != null and sink.held == null:
			return _grab(sink)
		job.claims.erase("sink")
		return _grab(_free(job, bot, "T", ""))
	if job.dish == null and dish.vessel == job.vessel and _fits(job, dish):
		job.dish = dish
	if dish != job.dish:
		# The only clean vessel around may still hold someone's leftovers: tip them out.
		if job.dish == null and dish.vessel == job.vessel:
			return _grab(_free(job, bot, "X", "", true))
		return _grab(_free(job, bot, "T", ""))
	if session.book.match_recipe(dish.vessel, dish.parts) == job.recipe_id:
		for o: Order in session.queue.orders:
			if o.recipe_id == job.recipe_id:
				return _grab(_free(job, bot, "V", "", true))
		# Nobody wants it any more: park it for later.
		var counter: Station = _free(job, bot, "T", "")
		if counter != null and bot.target == counter:
			brain.job = null
		return _grab(counter)
	var scoop: String = _last_scoop(job)
	if scoop != "":
		return _grab(_free(job, bot, GameData.stock_code(scoop), "", true))
	if job.parts.has("ca_phe") and not dish.parts.has("ca_phe"):
		return _grab(_claim(job, bot, "phin", "K"))
	return _grab(_claim(job, bot, "spot", "T"))


func _empty_handed(job: BotJob, bot: Player) -> Array:
	if job.dish == null:
		return _fetch_vessel(job, bot)
	var holder: Station = _station_of(job.dish)
	if session.book.match_recipe(job.vessel, job.dish.parts) == job.recipe_id:
		return _grab(holder)

	var all_parts: Array[String] = []
	all_parts.append_array(job.parts)
	all_parts.append_array(job.roll_parts)
	# 1. Rescue what is on the fire.
	for id: StringName in job.items:
		var item: ItemState = job.items[id]
		var at: Station = _station_of(item)
		if at is HeaterStation and item.heat != ItemState.Heat.RAW:
			return _grab(at)
	var forgotten: Station = _abandoned()
	if forgotten != null:
		return _grab(forgotten)
	# 2. Put slow things on the fire first.
	for part: String in all_parts:
		var wish: ItemState = ItemState.from_key(part)
		if wish.heat != ItemState.Heat.COOKED or _satisfied(job, part):
			continue
		if job.roll_parts.has(part) and _claim(job, bot, "roll", "R") == null:
			continue
		if _claim(job, bot, "heat_%s" % wish.id, GameData.heater_code(wish.id)) != null:
			return _crate(bot, wish.id)
	# 3. Chop.
	for id: StringName in job.items:
		var item: ItemState = job.items[id]
		var at: Station = _station_of(item)
		# A press that landed one tile off left it on a counter: pick it up again.
		if at != null and at.code == "T":
			return _grab(at)
		if at is BoardStation:
			return _grab(at) if item.chopped else [at, true]
	for part: String in all_parts:
		var wish: ItemState = ItemState.from_key(part)
		if not wish.chopped or wish.heat == ItemState.Heat.COOKED or _satisfied(job, part):
			continue
		if _claim(job, bot, "chop_%s" % wish.id, GameData.PREPS[GameData.prep_kind(wish.id)]) != null:
			return _crate(bot, wish.id)
	# 4. The rolling mat.
	var mat: RollStation = job.claims.get("roll") as RollStation
	if mat != null:
		# Not before every part this version wants: a smaller roll would match too early.
		if mat.held is DishState and session.book.match_recipe("roll", (mat.held as DishState).parts) == job.roll_id:
			return [mat, true]
		if mat.held is ItemState:
			job.items[StringName(job.roll_id)] = mat.held
			return _grab(mat)
	# 5. Plain ingredients.
	for part: String in all_parts:
		var wish: ItemState = ItemState.from_key(part)
		if wish.is_stateless() or wish.chopped or wish.heat == ItemState.Heat.COOKED or _satisfied(job, part):
			continue
		if job.roll_parts.has(part):
			if _claim(job, bot, "roll", "R") != null:
				return _crate(bot, wish.id)
		elif holder != null:
			return _crate(bot, wish.id)
	# 6. Only the scoops or the coffee are left.
	if _last_scoop(job) != "":
		return _grab(holder)
	if holder != null and job.parts.has("ca_phe") and not job.dish.parts.has("ca_phe") and not holder is PhinStation:
		return _grab(holder)
	return []


func _fetch_vessel(job: BotJob, bot: Player) -> Array:
	if int(session.stock[job.vessel]) != 0:
		return _grab(_free(job, bot, STACK_CODE[job.vessel], "", true))
	# Deal with whatever sits in a sink first, or nothing else can be washed.
	for s: Station in session.stations:
		var dish: DishState = s.held as DishState
		if s is SinkStation and dish != null and not _claimed_by_other(job, s) and not _owned(dish):
			if dish.dirty:
				job.claims["sink"] = s
				return [s, true]
			return _grab(s)
	var dirty_at: Station = null
	for s: Station in session.stations:
		var dish: DishState = s.held as DishState
		if s.burning or dish == null or dish.vessel != job.vessel or _owned(dish):
			continue
		if not dish.dirty:
			return _grab(s)
		dirty_at = s
	if dirty_at == null:
		# Ours may be queued behind another kind at the return: clear the front one.
		for s: Station in session.stations:
			if s is ReturnStation and _queued(s as ReturnStation, job.vessel):
				dirty_at = s
	if dirty_at != null and _claim(job, bot, "sink", "W") != null:
		return _grab(dirty_at)
	return []


func _queued(back: ReturnStation, vessel: String) -> bool:
	for dish: DishState in back.waiting:
		if dish.vessel == vessel:
			return true
	return false


## Ingredient key this job wants for an id, or "" when it no longer needs one.
func _wanted_key(job: BotJob, id: StringName) -> String:
	if job.roll_id != "" and id == StringName(job.roll_id):
		return "" if job.dish_has(job.roll_id) else job.roll_id
	for part: String in job.roll_parts + job.parts:
		if ItemState.from_key(part).id == id and not _placed(job, part):
			return part
	return ""


## The part is already in the dish or on the mat.
func _placed(job: BotJob, part: String) -> bool:
	if job.dish_has(part):
		return true
	if not job.roll_parts.has(part):
		return false
	if job.dish_has(job.roll_id) or job.items.has(StringName(job.roll_id)):
		return true
	var mat: Station = job.claims.get("roll") as Station
	if mat == null:
		return false
	if mat.held is ItemState:
		return true
	return mat.held is DishState and (mat.held as DishState).parts.has(part)


## Placed, or an ingredient for it is already being prepared.
func _satisfied(job: BotJob, part: String) -> bool:
	return _placed(job, part) or job.items.has(ItemState.from_key(part).id)


## The next stock to ladle once nothing but stocks is missing, else "".
func _last_scoop(job: BotJob) -> String:
	var next: String = ""
	for part: String in job.parts:
		if job.dish_has(part):
			continue
		if GameData.stock_code(part) == "":
			return ""
		if next == "":
			next = part
	return next


func _fits(job: BotJob, dish: DishState) -> bool:
	for part: String in dish.parts:
		if not job.parts.has(part):
			return false
	return true


## Drops bookkeeping for things that have been used up or thrown away.
func _release(job: BotJob, bot: Player) -> void:
	for id: StringName in job.items.keys():
		var item: ItemState = job.items[id]
		var at: Station = _station_of(item)
		# What is on a burning station is lost to this job.
		if bot.held != item and (at == null or at.burning) and not session.in_flight(item):
			job.items.erase(id)
	for purpose: String in job.claims.keys():
		var s: Station = job.claims[purpose]
		if s.burning:
			job.claims.erase(purpose)
			continue
		var done: bool = false
		if purpose.begins_with("heat_") or purpose.begins_with("chop_"):
			var id := StringName(purpose.substr(5))
			var part: String = ""
			for p: String in job.roll_parts + job.parts:
				if ItemState.from_key(p).id == id:
					part = p
			var item: ItemState = job.items.get(id) as ItemState
			if item != null:
				done = s.held != item and (item.chopped if purpose.begins_with("chop_") else item.heat != ItemState.Heat.RAW)
			else:
				done = _placed(job, part)
		elif purpose == "roll":
			var rolled := StringName(job.roll_id)
			done = job.dish_has(job.roll_id) or (job.items.has(rolled) and s.held != job.items[rolled])
		elif purpose == "phin":
			done = job.dish_has("ca_phe") and s.held != job.dish
		elif purpose == "sink":
			done = job.dish != null
		if done:
			job.claims.erase(purpose)


func _claim(job: BotJob, bot: Player, purpose: String, code: String) -> Station:
	var s: Station = job.claims.get(purpose) as Station
	if s != null:
		return s
	s = _free(job, bot, code, purpose)
	if s != null:
		job.claims[purpose] = s
	return s


## Whether the bot may throw what it holds at the station from where it stands: far
## enough to be worth it, landing exactly there, with nobody in the way to catch it.
func can_throw(bot: Player, station: Station) -> bool:
	var item: ItemState = bot.held as ItemState
	# A boat may have left by the time the item gets there.
	if not throws or item == null or station is TrashStation or station is BoatStation:
		return false
	var to := Vector3(station.position.x - bot.position.x, 0.0, station.position.z - bot.position.z)
	if to.length() < THROW_FROM:
		return false
	if session.hazards != null and session.hazards.closed() and session.hazards.on_lane(bot.position, BotBrain.FLEE_MARGIN):
		return false
	var help: Dictionary = ThrowSolver.aim(session, bot, to.normalized())
	if help.player != null:
		return false
	var land: Dictionary = ThrowSolver.solve(session, bot.position, help.dir, item, 0.0)
	if land.station != station:
		return false
	var path_end: Vector3 = bot.position + (help.dir as Vector3) * float(land.distance)
	var a := Vector2(bot.position.x, bot.position.z)
	var b := Vector2(path_end.x, path_end.z)
	for p: Player in session.players:
		if p == bot or p.held != null:
			continue
		var at := Vector2(p.position.x, p.position.z)
		if Geometry2D.get_closest_point_to_segment(at, a, b).distance_to(at) < GameData.num("catch_radius") + CATCH_MARGIN:
			return false
	return true


## Nearest station of a kind that nobody else has booked and, unless shared, is empty.
func _free(job: BotJob, bot: Player, code: String, purpose: String, shared: bool = false) -> Station:
	if purpose != "" and job != null and job.claims.has(purpose):
		return job.claims[purpose]
	var best: Station = null
	var best_d: float = INF
	for s: Station in session.stations:
		if s.code != code or s.burning or (not shared and (s.held != null or _claimed_by_other(job, s))):
			continue
		var d: float = s.position.distance_squared_to(bot.position)
		if session.hazards != null and _across_lane(s.position, bot.position):
			d += 25.0
		if d < best_d:
			best_d = d
			best = s
	return best


func _across_lane(a: Vector3, b: Vector3) -> bool:
	var h: Hazards = session.hazards
	return ((a.x if h.vertical else a.z) - h.center) * ((b.x if h.vertical else b.z) - h.center) < 0.0


func _claimed_by_other(job: BotJob, s: Station) -> bool:
	for b: BotBrain in _brains:
		if b.job != null and b.job != job and b.job.claims.values().has(s):
			return true
	return false


## A stove or board blocked by food that no job knows any more: its cook lost the order
## meanwhile. After a fire also burnt or forgotten food on a counter, and a mat or a coffee
## filter that the firefighter's job left full.
func _abandoned() -> Station:
	for s: Station in session.stations:
		if s.burning or s.held == null:
			continue
		if _had_fire and not _claimed_by_other(null, s):
			if s is RollStation or (s is PhinStation and s.held is DishState and not _owned(s.held as DishState)):
				return s
		var item: ItemState = s.held as ItemState
		if item == null or not (s is HeaterStation or s is BoardStation or (_had_fire and s is CounterStation)):
			continue
		if not _brains.any(func(b: BotBrain) -> bool: return b.job != null and b.job.items.values().has(item)):
			return s
	return null


func _owned(dish: DishState) -> bool:
	for b: BotBrain in _brains:
		if b.job != null and b.job.dish == dish:
			return true
	return false


func _station_of(thing: RefCounted) -> Station:
	for s: Station in session.stations:
		if s.held == thing:
			return s
	return null


func _crate(bot: Player, id: StringName) -> Array:
	return _grab(_free(null, bot, String(GameData.items()[String(id)].code), "", true))


func _grab(station: Station) -> Array:
	return [] if station == null else [station, false]
