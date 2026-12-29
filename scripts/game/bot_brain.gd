class_name BotBrain extends RefCounted
## Steers one bot: walks to the station the director asks for using a tile path,
## turns to it and presses the same buttons a person would.

const PRESS_PAUSE: float = 0.18
const STUCK_AFTER: float = 0.5
const STUCK_RADIUS: float = 0.2
const WIGGLE_TIME: float = 0.3
const BACK_OFF_TIME: float = 0.6
const CROWDED: float = 0.85
## A bot this close to a closed lane counts as on it, and looks this far ahead.
const FLEE_MARGIN: float = 0.15
const LOOK_AHEAD: float = 0.45
## How long the button is held before letting go of a throw.
const THROW_HOLD: float = 0.25
## A fire this close is sprayed from where the bot stands.
const SPRAY_FROM: float = 2.0
## How far outside a slam ring a bot wants to be.
const DODGE_MARGIN: float = 0.15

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
## The way being walked leads to a spot to spray from, not to a station to use.
var _to_spray: bool = false
var _approach := Vector2i(-1, -1)
var _throw_to: Station = null
var _throw_left: float = 0.0
## Our item in the air.
var _sent: ItemState = null
## A slow bot (see BotDirector.pause): time still to stand, and what it last did.
var _rest: float = 0.0
var _held_was: String = ""
var _action_was: StringName = &""


func _init(p_director: BotDirector, p_player: Player) -> void:
	director = p_director
	player = p_player


func think(delta: float) -> void:
	var input: PlayerInput = player.input
	input.move = Vector2.ZERO
	input.interact_held = false
	_pause = maxf(_pause - delta, 0.0)
	var hazards: Hazards = director.session.hazards
	if player.stun_left > 0.0:
		_throw_to = null
	if hazards != null and hazards.closed() and hazards.on_lane(player.position, FLEE_MARGIN):
		# Better to keep the item than to throw it while running.
		player.cancel_aim()
		_throw_to = null
		_flee(hazards)
		return
	var boss: Boss = director.session.boss
	if boss != null and director.dodges and player.stun_left <= 0.0 and boss.danger(player.position, DODGE_MARGIN):
		player.cancel_aim()
		_throw_to = null
		_dodge(boss)
		return
	if director.pause > 0.0 and _resting(delta):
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
	if boss != null and director.dodges:
		_keep_out(boss)


func _act(delta: float) -> void:
	var input: PlayerInput = player.input
	if _wiggle > 0.0:
		_wiggle -= delta
		input.move = _wiggle_dir
		return
	if _sent != null:
		if director.session.in_flight(_sent):
			return
		_sent = null
	var want: Array = director.next_action(self, delta)
	waiting = false
	if _throw_to != null and (want.is_empty() or want[0] != _throw_to or want[1] or not player.held is ItemState):
		player.cancel_aim()
		_throw_to = null
	if want.is_empty():
		_dest = null
		if job != null or not _pick_up():
			_yield()
		return
	var station: Station = want[0]
	var work: bool = want[1]
	var spray: bool = want.size() > 2
	if spray != _to_spray:
		_to_spray = spray
		_approach = Vector2i(-1, -1)
	if spray:
		_spray_at(station, delta)
		return
	if _throw_to != null or (not work and director.can_throw(player, station)):
		_throw(station, delta)
		return
	if player.target == station:
		_stuck = 0.0
		if work:
			input.interact_held = true
		elif _pause <= 0.0:
			input.press_grab()
			_pause = PRESS_PAUSE
		return
	_walk_to(station, delta)


## Walks until the fire is in range, then turns to it and holds the work button.
func _spray_at(station: Station, delta: float) -> void:
	var to := Vector2(station.position.x - player.position.x, station.position.z - player.position.z)
	if to.length() > SPRAY_FROM:
		_walk_to(station, delta)
		return
	_stuck = 0.0
	player.input.move = to.normalized() * 0.05
	player.input.interact_held = true


## Turns to the station, holds the button a moment and lets go.
func _throw(station: Station, delta: float) -> void:
	var input: PlayerInput = player.input
	if _throw_to == null:
		_throw_to = station
		_throw_left = THROW_HOLD
	# Too small a push to walk anywhere, but it turns the cook.
	input.move = Vector2(station.position.x - player.position.x, station.position.z - player.position.z).normalized() * 0.05
	_throw_left -= delta
	_stuck = 0.0
	if _throw_left > 0.0:
		input.interact_held = true
		return
	_throw_to = null
	_approach = Vector2i(-1, -1)
	if director.can_throw(player, station):
		_sent = player.held as ItemState
	else:
		player.cancel_aim()


## With no job, picks up whatever lies within reach, to be put away.
func _pick_up() -> bool:
	if player.held != null or _pause > 0.0:
		return false
	if player.loose_target != null:
		player.input.press_grab()
		_pause = PRESS_PAUSE
		return true
	for item: LooseItem in director.session.loose:
		var to := Vector2(item.position.x - player.position.x, item.position.z - player.position.z)
		if to.length() <= Player.LOOSE_REACH:
			player.input.move = to.normalized() * 0.05
			return true
	return false


func _walk_to(station: Station, delta: float) -> void:
	var session: GameSession = director.session
	var here: Vector2i = session.tile_at(player.position)
	if station != _dest or _approach.x < 0:
		_dest = station
		_approach = director.spray_tile(here, station, player) if _to_spray \
				else director.approach_tile(here, station, player)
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
	# Far enough that two cooks shoving each other to and fro do not count as moving.
	if player.position.distance_squared_to(_last_pos) > STUCK_RADIUS * STUCK_RADIUS:
		_last_pos = player.position
		_stuck = 0.0
		return
	_stuck += delta
	if _stuck > STUCK_AFTER:
		_stuck = 0.0
		_wiggle = WIGGLE_TIME
		_wiggle_dir = Vector2.from_angle(director.rng.randf() * TAU)
		_approach = Vector2i(-1, -1)
		_back_off()


## Head on with a cook of an earlier seat, where neither can pass: this one gives way.
func _back_off() -> void:
	for other: Player in director.session.players:
		var away := Vector2(player.position.x - other.position.x, player.position.z - other.position.z)
		if other.slot.index < player.slot.index and away.length() < CROWDED:
			_wiggle = BACK_OFF_TIME
			_wiggle_dir = _out_of(away.normalized())
			return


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


## Just did something: a slow bot takes its time before the next step.
func _resting(delta: float) -> bool:
	var now: String = Station.visual_key(player.held)
	if now != _held_was or (_action_was != &"" and player.action == &""):
		_rest = director.pause
	_held_was = now
	_action_was = player.action
	_rest -= delta
	return _rest > 0.0


## Out of a slam ring, to the nearest tile outside all of them.
func _dodge(boss: Boss) -> void:
	var session: GameSession = director.session
	var level: LevelConfig = session.level
	var here: Vector2i = session.tile_at(player.position)
	var came: Dictionary = {here: here}
	var todo: Array[Vector2i] = [here]
	var i: int = 0
	while i < todo.size():
		var t: Vector2i = todo[i]
		i += 1
		var closed: bool = session.hazards != null and session.hazards.closed() and session.hazards.lane_tiles.has(t)
		if not closed and not boss.danger(level.tile_position(t.x, t.y), DODGE_MARGIN):
			while came[t] != here and t != here:
				t = came[t]
			var to: Vector3 = level.tile_position(t.x, t.y) - player.position
			player.input.move = Vector2(to.x, to.z).normalized()
			break
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var n: Vector2i = t + d
			if not came.has(n) and n.x >= 0 and n.y >= 0 and n.x < level.size().x and n.y < level.size().y \
					and LevelValidator.is_floor(level.layout[n.y][n.x]):
				came[n] = t
				todo.append(n)
	_wiggle = 0.0
	_stuck = 0.0
	_approach = Vector2i(-1, -1)


## Whatever the bot wanted to do, it does not walk into a slam ring.
func _keep_out(boss: Boss) -> void:
	var move: Vector2 = player.input.move
	if move != Vector2.ZERO and boss.danger(player.position + Vector3(move.x, 0.0, move.y) * LOOK_AHEAD, DODGE_MARGIN):
		player.input.move = Vector2.ZERO
		waiting = true
		_stuck = 0.0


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
			player.input.move = _out_of(away.normalized()) * 0.6
			return


## Backed into a corner, a cook would be pinned there by whoever wants to pass: it
## steps out along the side that the other is not on.
func _out_of(away: Vector2) -> Vector2:
	if _open(Vector2(signf(away.x), 0.0)) or _open(Vector2(0.0, signf(away.y))):
		return away
	if absf(away.x) > absf(away.y):
		return Vector2(0.0, -signf(away.y))
	return Vector2(-signf(away.x), 0.0)


## Floor on this side, a little further than the cook's own edge.
func _open(side: Vector2) -> bool:
	if side == Vector2.ZERO:
		return false
	var level: LevelConfig = director.session.level
	var at: Vector3 = player.position + Vector3(side.x, 0.0, side.y) * (Player.RADIUS + 0.1)
	var tile: Vector2i = director.session.tile_at(at)
	return tile.x >= 0 and tile.y >= 0 and tile.x < level.size().x and tile.y < level.size().y \
			and LevelValidator.is_floor(level.layout[tile.y][tile.x])
