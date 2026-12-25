class_name ThrowSolver extends RefCounted
## Where a thrown ingredient comes down, where the aim help turns it, and how high it flies.
## All distances are flat, measured along the throw from the spot it was thrown from.

const STEP: float = 0.05
## A floor landing nearer than this is refused.
const MIN_FLOOR: float = 1.0
## How far inside a station's tile the item counts as landed on it.
const INTO_TILE: float = 0.3
## Room left between an item on the floor and a station next to it.
const FLOOR_CLEAR: float = 0.25
## Nobody closer than this along the throw catches it: a friend at the thrower's side must not.
const CATCH_AHEAD: float = 0.35
const AIM_PLAYER_ANGLE: float = 14.0
const AIM_STATION_ANGLE: float = 10.0
## Height the item leaves the hand at.
const HAND_HEIGHT: float = 1.1
## Lowest the item passes over a lane: above the roof of the train (1.7 m, as modelled).
const LANE_CLEAR: float = 1.95
const MAX_PEAK: float = 2.8


## {kind, distance, at: Vector3, station} with kind &"station", &"floor", &"lost" (water)
## or &"none". `start` is the distance already flown: nothing behind it can be landed on.
static func solve(session: GameSession, from: Vector3, dir: Vector3, item: ItemState, start: float) -> Dictionary:
	var reach: float = GameData.num("throw_range")
	var nearest: float = GameData.num("throw_min")
	var level: LevelConfig = session.level
	var size: Vector2i = level.size()
	var open := PackedFloat32Array()
	var last_tile := Vector2i(-9, -9)
	var entry: float = 0.0
	for i: int in int(reach / STEP + 0.001) + 1:
		var d: float = i * STEP
		var tile: Vector2i = session.tile_at(from + dir * d)
		if tile.x < 0 or tile.y < 0 or tile.x >= size.x or tile.y >= size.y:
			break
		if tile != last_tile:
			last_tile = tile
			entry = d
		var station: Station = session.station_at(tile)
		if station != null:
			var away: float = Vector2(station.position.x - from.x, station.position.z - from.z).length()
			if entry + INTO_TILE >= start and away >= nearest and station.can_receive(item):
				return {"kind": &"station", "distance": entry + INTO_TILE, "at": station.position, "station": station}
			continue
		var c: String = level.layout[tile.y][tile.x]
		if LevelValidator.is_floor(c) or c == LevelValidator.WATER_CHAR:
			open.append(d)
	for i: int in range(open.size() - 1, -1, -1):
		var d: float = open[i]
		var at: Vector3 = from + dir * d
		at.y = 0.0
		var tile: Vector2i = session.tile_at(at)
		var water: bool = level.layout[tile.y][tile.x] == LevelValidator.WATER_CHAR
		if not water and _by_station(session, at):
			continue
		var kind: StringName = &"lost" if water else &"floor"
		if not water and d < MIN_FLOOR:
			kind = &"none"
		return {"kind": kind, "distance": d, "at": at, "station": null}
	return {"kind": &"none", "distance": 0.0, "at": Vector3(from.x, 0.0, from.z), "station": null}


static func _by_station(session: GameSession, at: Vector3) -> bool:
	for x: float in [-FLOOR_CLEAR, 0.0, FLOOR_CLEAR]:
		for z: float in [-FLOOR_CLEAR, 0.0, FLOOR_CLEAR]:
			if session.station_at(session.tile_at(at + Vector3(x, 0.0, z))) != null:
				return true
	return false


## Who takes the throw out of the air before it gets to `land`: {player, distance}, or {}.
static func catcher(session: GameSession, from: Vector3, dir: Vector3, land: Dictionary, thrower: Player) -> Dictionary:
	var out: Dictionary = {}
	for p: Player in session.players:
		if p == thrower or not p.can_catch():
			continue
		var enter: float = _reach_at(p, from, dir)
		if enter <= float(land.distance) and (out.is_empty() or enter < float(out.distance)):
			out = {"player": p, "distance": enter}
	return out


## Distance flown at which the item comes within reach of a cook, or INF.
static func _reach_at(p: Player, from: Vector3, dir: Vector3) -> float:
	var radius: float = GameData.num("catch_radius")
	var to := Vector3(p.position.x - from.x, 0.0, p.position.z - from.z)
	var along: float = to.dot(dir)
	var aside: float = (to - dir * along).length()
	if along < CATCH_AHEAD or aside > radius:
		return INF
	return maxf(along - sqrt(radius * radius - aside * aside), 0.0)


## {dir, player}: the direction a throw by this cook takes, and whom it is meant for.
static func aim(session: GameSession, thrower: Player, facing: Vector3) -> Dictionary:
	var item: ItemState = thrower.held as ItemState
	if item == null:
		return {"dir": facing, "player": null}
	var reach: float = GameData.num("throw_range")
	var best: Vector3 = facing
	var best_dot: float = cos(deg_to_rad(AIM_PLAYER_ANGLE))
	var friend: Player = null
	for p: Player in session.players:
		if p == thrower or not p.can_catch():
			continue
		var to := Vector3(p.position.x - thrower.position.x, 0.0, p.position.z - thrower.position.z)
		var d: float = to.length()
		if d > 0.01 and d <= reach and facing.dot(to / d) >= best_dot \
				and catcher(session, thrower.position, to / d, solve(session, thrower.position, to / d, item, 0.0), thrower).get("player") == p:
			best_dot = facing.dot(to / d)
			best = to / d
			friend = p
	if friend != null:
		return {"dir": best, "player": friend}
	best_dot = cos(deg_to_rad(AIM_STATION_ANGLE))
	var nearest: float = GameData.num("throw_min")
	for s: Station in session.stations:
		# Empty counters are everywhere, and nobody means to aim at the bin.
		if s is TrashStation or (s is CounterStation and s.held == null) or not session.station_grid.has(s.tile):
			continue
		var to := Vector3(s.position.x - thrower.position.x, 0.0, s.position.z - thrower.position.z)
		var d: float = to.length()
		if d >= nearest and d <= reach and facing.dot(to / d) >= best_dot and s.can_receive(item) \
				and solve(session, thrower.position, to / d, item, 0.0).station == s:
			best_dot = facing.dot(to / d)
			best = to / d
	return {"dir": best, "player": null}


## Extra height in the middle of a flight from (d0, y0) to (d1, y1): enough to read as a
## throw, and to pass over whatever runs on a lane underneath.
static func peak(session: GameSession, from: Vector3, dir: Vector3, d0: float, y0: float, d1: float, y1: float) -> float:
	var out: float = 0.35 + 0.1 * maxf(d1 - d0, 0.0)
	var hazards: Hazards = session.hazards
	if hazards == null or d1 <= d0:
		return out
	for i: int in range(2, 19):
		var s: float = i / 20.0
		if hazards.on_lane(from + dir * lerpf(d0, d1, s)):
			out = maxf(out, (LANE_CLEAR - lerpf(y0, y1, s)) / (4.0 * s * (1.0 - s)))
	return minf(out, MAX_PEAK)


## Height a share s (0..1) of the way along the arc.
static func height(y0: float, y1: float, top: float, s: float) -> float:
	return lerpf(y0, y1, s) + 4.0 * top * s * (1.0 - s)
