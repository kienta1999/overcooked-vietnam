extends GutTest
## Shared helpers for tests that run a real GameSession, faster than real time.

const SPEEDUP: int = 20

var _old_ticks: int
var _old_scale: float
var _old_max: int


func before_all() -> void:
	_old_ticks = Engine.physics_ticks_per_second
	_old_scale = Engine.time_scale
	_old_max = Engine.max_physics_steps_per_frame


func fast(on: bool) -> void:
	# Ticks and time scale rise together, so every tick still simulates 1/60 s.
	Engine.physics_ticks_per_second = _old_ticks * SPEEDUP if on else _old_ticks
	Engine.time_scale = float(SPEEDUP) if on else _old_scale
	Engine.max_physics_steps_per_frame = SPEEDUP * 3 if on else _old_max


func after_each() -> void:
	fast(false)


static func bot_slots(n: int) -> Array[PlayerSlot]:
	var out: Array[PlayerSlot] = []
	for i: int in n:
		out.append(PlayerSlot.new(i, -2))
	return out


func make_session(level_id: String, players: int, rng_seed: int = 1) -> GameSession:
	var s: GameSession = GameSession.create(level_id, bot_slots(players), rng_seed)
	add_child_autofree(s)
	return s


## Runs physics frames until the condition holds or too much game time passed.
func run_until(s: GameSession, done: Callable, max_game_seconds: float) -> bool:
	var limit: int = s.tick_count + int(max_game_seconds * 60.0)
	fast(true)
	while not done.call() and s.tick_count < limit and s.phase != GameSession.Phase.DONE:
		await get_tree().physics_frame
	fast(false)
	return done.call()


## Vessels of one kind anywhere in the kitchen; constant on washing levels.
static func count_vessels(s: GameSession, vessel: String) -> int:
	var n: int = maxi(int(s.stock[vessel]), 0)
	for p: Player in s.players:
		if p.held is DishState and (p.held as DishState).vessel == vessel:
			n += 1
	for st: Station in s.stations:
		var held: Array = [st.held]
		if st is ReturnStation:
			held.append_array((st as ReturnStation).waiting)
		for thing: Variant in held:
			if thing is DishState and (thing as DishState).vessel == vessel:
				n += 1
	for r: Dictionary in s.returning:
		if r.vessel == vessel:
			n += 1
	return n
