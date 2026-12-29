class_name Fires extends RefCounted
## All the fire of one level with an extinguisher stand: which stations burn, how fire
## spreads and how it is put out. No random numbers, so a run can be repeated.

## The order in which a fire picks the neighbour it spreads to.
const SIDES: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]
const LOOP_SFX_EVERY: float = 1.0
const SPRAY_SFX_EVERY: float = 0.25
const EPS: float = 0.0001

var session: GameSession
var stand: StandStation
var extinguisher := Extinguisher.new()
## Stations set on fire so far.
var lit: int = 0

## Burning stations, oldest first.
var _burning: Array[Fire] = []
## Station that was put out -> seconds it still cannot catch fire again.
var _safe: Dictionary = {}
var _loop_in: float = 0.0
var _spray_in: float = 0.0
var _sprayed: bool = false

var _spread_time: float = GameData.num("fire_spread")
var _max: int = int(GameData.num("fire_max"))
var _out_time: float = GameData.num("fire_out")
var _regrow: float = GameData.num("fire_regrow")
var _safe_time: float = GameData.num("fire_safe")
var _range: float = GameData.num("spray_range")
var _cos: float = cos(deg_to_rad(GameData.num("spray_angle")))


class Fire:
	var station: Station
	## 1 is full, 0 is out.
	var strength: float = 1.0
	var spread_left: float = 0.0
	var sprayed: bool = false
	var flames: Node3D


func setup(p_session: GameSession, p_stand: StandStation) -> void:
	session = p_session
	stand = p_stand
	if session.player_count == 1:
		_spread_time *= GameData.num("fire_solo_spread")
	stand.set_held(extinguisher)


func count() -> int:
	return _burning.size()


func is_burning(station: Station) -> bool:
	return _find(station) != null


func strength(station: Station) -> float:
	var fire: Fire = _find(station)
	return 0.0 if fire == null else fire.strength


## Burning stations, oldest first.
func stations() -> Array[Station]:
	var out: Array[Station] = []
	for fire: Fire in _burning:
		out.append(fire.station)
	return out


func can_ignite(station: Station) -> bool:
	return not station.burning and station.can_burn() and not _safe.has(station)


## Sets a station on fire, unless it cannot burn, was just put out or the kitchen is full
## of fire already.
func ignite(station: Station) -> void:
	if station == null or not can_ignite(station) or _burning.size() >= _max:
		return
	lit += 1
	station.scorch()
	station.set_burning(true)
	var fire := Fire.new()
	fire.station = station
	fire.spread_left = _spread_time
	fire.flames = FireArt.flames()
	fire.flames.position.y = station.top_height()
	station.add_child(fire.flames)
	fire.flames.reset_physics_interpolation()
	_burning.append(fire)
	session.sound(&"fire_start", station.position)
	for p: Player in session.players:
		if p.slot.device >= 0:
			PlayerManager.rumble(p.slot.device, 0.3, 0.0, 0.15)
	if _burning.size() == 1:
		_loop_in = LOOP_SFX_EVERY
		session.event_changed.emit(&"fire", true)


## One tick of the extinguisher in this cook's hands. True when a fire was hit.
func spray(player: Player, delta: float) -> bool:
	_sprayed = true
	_spray_in -= delta
	if _spray_in <= EPS:
		_spray_in += SPRAY_SFX_EVERY
		session.sound(&"spray", player.position)
		if player.slot.device >= 0:
			PlayerManager.rumble(player.slot.device, 0.15, 0.0, SPRAY_SFX_EVERY)
	var hit: bool = false
	for fire: Fire in _burning.duplicate():
		var to := Vector3(fire.station.position.x - player.position.x, 0.0, fire.station.position.z - player.position.z)
		var d: float = to.length()
		if d > _range or (d > 0.001 and player.facing.dot(to / d) < _cos):
			continue
		hit = true
		fire.sprayed = true
		fire.strength -= delta / _out_time
		if fire.strength <= EPS:
			_put_out(fire)
	return hit


func tick(delta: float) -> void:
	if not _sprayed:
		_spray_in = 0.0
	_sprayed = false
	for station: Station in _safe.keys():
		_safe[station] = float(_safe[station]) - delta
		if float(_safe[station]) <= EPS:
			_safe.erase(station)
	if _burning.is_empty():
		return
	# A copy: a fire that starts now only spreads later.
	for fire: Fire in _burning.duplicate():
		if not fire.sprayed:
			fire.strength = minf(fire.strength + _regrow * delta / _out_time, 1.0)
		fire.sprayed = false
		fire.flames.call(&"set_strength", fire.strength)
		fire.spread_left -= delta
		if fire.spread_left <= EPS:
			fire.spread_left += _spread_time
			_spread(fire.station)
	_loop_in -= delta
	if _loop_in <= EPS:
		_loop_in += LOOP_SFX_EVERY
		session.sound(&"fire_loop", _burning[0].station.position)


## The extinguisher was lost by a cook: it is back on its stand at once.
func send_home() -> void:
	stand.set_held(extinguisher)
	session.effect(&"poof", stand.position + Vector3(0, stand.top_height() + 0.3, 0))


func _spread(from: Station) -> void:
	for side: Vector2i in SIDES:
		var next: Station = session.station_at(from.tile + side)
		if next != null and next.can_burn() and not next.burning and not _safe.has(next):
			ignite(next)
			return


func _put_out(fire: Fire) -> void:
	_burning.erase(fire)
	fire.flames.queue_free()
	fire.station.set_burning(false)
	_safe[fire.station] = _safe_time
	FireArt.effect(session, &"fire_out", fire.station.position + Vector3(0, fire.station.top_height() + 0.3, 0))
	session.sound(&"fire_out", fire.station.position)
	if _burning.is_empty():
		session.event_changed.emit(&"fire", false)


func _find(station: Station) -> Fire:
	for fire: Fire in _burning:
		if fire.station == station:
			return fire
	return null
