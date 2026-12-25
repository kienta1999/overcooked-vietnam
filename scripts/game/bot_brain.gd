class_name BotBrain extends RefCounted
## Steers one bot: walks to the station the director asks for using a tile path,
## turns to it and presses the same buttons a person would.

const PRESS_PAUSE: float = 0.18
const STUCK_AFTER: float = 0.5
const WIGGLE_TIME: float = 0.3

var director: BotDirector
var player: Player
var job: BotJob = null
var _pause: float = 0.0
var _stuck: float = 0.0
var _wiggle: float = 0.0
var _wiggle_dir := Vector2.ZERO
var _last_pos := Vector3.ZERO
var _dest: Station = null
var _approach := Vector2i(-1, -1)


func _init(p_director: BotDirector, p_player: Player) -> void:
	director = p_director
	player = p_player


func think(delta: float) -> void:
	var input: PlayerInput = player.input
	input.move = Vector2.ZERO
	input.interact_held = false
	_pause = maxf(_pause - delta, 0.0)
	if _wiggle > 0.0:
		_wiggle -= delta
		input.move = _wiggle_dir
		return
	var want: Array = director.next_action(self, delta)
	if want.is_empty():
		_dest = null
		_yield()
		return
	var station: Station = want[0]
	var work: bool = want[1]
	if player.target == station:
		_stuck = 0.0
		if work:
			input.interact_held = true
		elif _pause <= 0.0:
			input.press_grab()
			_pause = PRESS_PAUSE
		return
	_walk_to(station, delta)


func _walk_to(station: Station, delta: float) -> void:
	var session: GameSession = director.session
	var here: Vector2i = session.tile_at(player.position)
	if station != _dest or _approach.x < 0:
		_dest = station
		_approach = director.approach_tile(here, station, player)
	if _approach.x < 0:
		return
	var goal: Vector3 = session.level.tile_position(_approach.x, _approach.y)
	var toward := Vector2(station.position.x - goal.x, station.position.z - goal.z)
	var off := Vector2(player.position.x - goal.x, player.position.z - goal.z)
	var lateral: float = absf(off.x * toward.y - off.y * toward.x)
	if here == _approach and lateral < 0.2:
		var at := Vector2(station.position.x - player.position.x, station.position.z - player.position.z)
		player.input.move = at.normalized() * 0.3
	else:
		var path: Array[Vector2i] = director.path(here, _approach, player)
		var next: Vector3 = goal
		if path.size() > 1:
			next = session.level.tile_position(path[1].x, path[1].y)
		var step := Vector2(next.x - player.position.x, next.z - player.position.z)
		player.input.move = step.normalized() * clampf(step.length() * 2.5, 0.35, 1.0)
	_watch_stuck(delta)


func _watch_stuck(delta: float) -> void:
	if player.position.distance_squared_to(_last_pos) > 0.0009:
		_last_pos = player.position
		_stuck = 0.0
		return
	_stuck += delta
	if _stuck > STUCK_AFTER:
		_stuck = 0.0
		_wiggle = WIGGLE_TIME
		_wiggle_dir = Vector2.from_angle(director.rng.randf() * TAU)
		_approach = Vector2i(-1, -1)


## With nothing to do, get out of the way of the others.
func _yield() -> void:
	for other: Player in director.session.players:
		if other == player:
			continue
		var away := Vector2(player.position.x - other.position.x, player.position.z - other.position.z)
		if away.length() < 1.1 and Vector2(other.velocity.x, other.velocity.z).length() < 4.0:
			player.input.move = away.normalized() * 0.6
			return
