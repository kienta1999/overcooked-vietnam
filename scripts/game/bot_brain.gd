class_name BotBrain extends RefCounted
## Steers one bot: walks to the station the director asks for using a tile path,
## turns to it and presses the same buttons a person would.

const PRESS_PAUSE: float = 0.18
const STUCK_AFTER: float = 0.5
const WIGGLE_TIME: float = 0.3
## A bot this close to a closed lane counts as on it, and looks this far ahead.
const FLEE_MARGIN: float = 0.15
const LOOK_AHEAD: float = 0.45

var director: BotDirector
var player: Player
var job: BotJob = null
## Standing at a closed lane until it opens.
var waiting: bool = false
## Way across a bridge (-1 or +1) while on it or stepping onto it, else 0.
var crossing: int = 0
var crossing_row: int = -1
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
	var hazards: Hazards = director.session.hazards
	if hazards != null and hazards.closed() and hazards.on_lane(player.position, FLEE_MARGIN):
		_flee(hazards)
		return
	var here: Vector2i = director.session.tile_at(player.position)
	var was: int = crossing
	crossing = 0
	_act(delta)
	# Still on the bridge without a path this tick: keep the claim.
	if crossing == 0 and not waiting and director.bridge.has(here):
		crossing = was
		crossing_row = here.y
	if hazards != null and hazards.closed():
		_hold_back(hazards)


func _act(delta: float) -> void:
	var input: PlayerInput = player.input
	if _wiggle > 0.0:
		_wiggle -= delta
		input.move = _wiggle_dir
		return
	var want: Array = director.next_action(self, delta)
	waiting = false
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
		var hazards: Hazards = session.hazards
		if hazards != null and hazards.closed() and path.size() > 1 and hazards.lane_tiles.has(path[1]):
			waiting = true
			_stuck = 0.0
			return
		if path.size() > 1 and _must_wait(here, path[1]):
			return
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


## Off a lane that something is about to cross, by the shortest way.
func _flee(hazards: Hazards) -> void:
	var here: Vector2i = director.session.tile_at(player.position)
	var to: Vector3
	if hazards.lane_tiles.has(here):
		var t: Vector2i = hazards.escape_step(here)
		to = director.session.level.tile_position(t.x, t.y) - player.position
	else:
		# Only brushing the edge: straight away from it.
		var side: float = signf((player.position.x if hazards.vertical else player.position.z) - hazards.center)
		to = Vector3(side, 0, 0) if hazards.vertical else Vector3(0, 0, side)
	player.input.move = Vector2(to.x, to.z).normalized()
	_wiggle = 0.0
	_stuck = 0.0
	_approach = Vector2i(-1, -1)


## Whatever the bot wanted to do, it does not step onto a closed lane.
func _hold_back(hazards: Hazards) -> void:
	var move: Vector2 = player.input.move
	var ahead: Vector3 = player.position + Vector3(move.x, 0.0, move.y) * LOOK_AHEAD
	if not hazards.on_lane(ahead, FLEE_MARGIN):
		return
	if hazards.vertical:
		player.input.move.x = 0.0
	else:
		player.input.move.y = 0.0


## Claims the bridge before stepping on it, or stands clear while it is used the other way.
func _must_wait(here: Vector2i, next: Vector2i) -> bool:
	var on: bool = director.bridge.has(here)
	if not on and not director.bridge.has(next):
		return false
	var dir: int = signi(next.x - here.x)
	if dir == 0:
		return false
	if director.bridge_taken(self, next.y, dir):
		if not on:
			waiting = true
			_stuck = 0.0
			_stand_clear(next, dir)
			return true
		# Met in the middle: the later seat backs off.
		for other: BotBrain in director.others_crossing(self, -dir, here.y):
			if other.player.slot.index < player.slot.index:
				player.input.move = Vector2(-dir, 0.0)
				crossing = -dir
				crossing_row = here.y
				return true
	crossing = dir
	crossing_row = next.y
	return false


## Away from the end of the bridge, so whoever is on it can step off.
func _stand_clear(entry: Vector2i, dir: int) -> void:
	var mouth: Vector3 = director.session.level.tile_position(entry.x - dir, entry.y)
	var away := Vector2(player.position.x - mouth.x, player.position.z - mouth.z)
	if away.length() < 1.4:
		player.input.move = Vector2(-dir * 0.5, -1.0).normalized() * 0.7


## With nothing to do, get out of the way of the others.
func _yield() -> void:
	var here: Vector2i = director.session.tile_at(player.position)
	if director.bridge.has(here) or director.mouths.has(here):
		# Idle cooks do not stand on the bridge or at its ends.
		# The river is in the middle of the map.
		var side: float = -1.0 if player.position.x < 0.0 else 1.0
		player.input.move = Vector2(side, -0.6 if director.mouths.has(here) else 0.0).normalized() * 0.6
		return
	for other: Player in director.session.players:
		if other == player:
			continue
		var away := Vector2(player.position.x - other.position.x, player.position.z - other.position.z)
		if away.length() < 1.1:
			player.input.move = away.normalized() * 0.6
			return
