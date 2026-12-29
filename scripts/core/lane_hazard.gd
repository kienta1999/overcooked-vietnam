class_name LaneHazard extends RefCounted
## Timetable and movement of whatever crosses a lane (train or scooter). Offsets
## are metres along the lane, 0 at the map edge on the -X or -Z side.

signal warned
signal started
signal finished

const EPS: float = 0.0001

var kind: StringName = &""
## &"idle", &"warning" or &"active".
var state: StringName = &"idle"
## +1 drives towards +X or +Z, -1 the other way. Set when the pass is announced.
var direction: int = 1
## Number of the announced or running pass, from 0; -1 before the first.
var pass_index: int = -1
## Vehicles in this pass.
var count: int = 1
var length: float = 1.0
var lane_length: float = 0.0
var every: float = 0.0
var elapsed: float = 0.0
## No timetable of its own: passes come from call_pass().
var called: bool = false
## The vehicles drive side by side instead of one behind the other.
var abreast: bool = false

var _scooters: int = 0
var _warning: float = 0.0
var _speed: float = 1.0
var _total: float = 0.0
var _next_at: float = 0.0
var _lead: float = GameData.num("hazard_lead")
var _gap: float = GameData.num("scooter_pair_gap")


## `total` is the length of the level; without it there are never two scooters.
func setup(cfg: Dictionary, p_lane_length: float, players: int, total: float = 0.0) -> void:
	kind = StringName(String(cfg.id))
	lane_length = p_lane_length
	called = bool(cfg.get("called", false))
	if called:
		every = INF
		_next_at = INF
		_total = 0.0
		elapsed = 0.0
		state = &"idle"
		pass_index = -1
		return
	length = float(cfg.length)
	_speed = float(cfg.speed)
	_warning = float(cfg.warning)
	every = float(cfg.every) * (GameData.num("hazard_solo_every") if players == 1 else 1.0)
	_next_at = float(cfg.first)
	_total = total
	elapsed = 0.0
	state = &"idle"
	pass_index = -1
	direction = 1
	count = 1


## One pass now: a train, or two scooters side by side.
func call_pass(p_kind: StringName, cfg: Dictionary) -> void:
	kind = p_kind
	length = float(cfg.length)
	_speed = float(cfg.speed)
	_warning = float(cfg.warning)
	_next_at = elapsed + _warning
	state = &"warning"
	pass_index += 1
	abreast = kind == &"scooter"
	count = 2 if abreast else 1
	_gap = 0.0
	direction = 1
	if abreast:
		direction = 1 if _scooters % 2 == 0 else -1
		_scooters += 1
	warned.emit()


## Seconds a called pass takes from starting to leaving.
func pass_time(p_kind: StringName, cfg: Dictionary) -> float:
	var train: float = lane_length + 2.0 * _lead + float(cfg.length)
	return train / float(cfg.speed)


func tick(delta: float) -> void:
	elapsed += delta
	if state == &"idle" and elapsed >= _next_at - _warning - EPS:
		_announce()
	if state == &"warning" and elapsed >= _next_at - EPS:
		state = &"active"
		started.emit()
	if state == &"active" and _travelled() >= _distance() - EPS:
		state = &"idle"
		_next_at += every
		finished.emit()


## Centres of the vehicles along the lane, first one in front; empty unless active.
func positions() -> Array[float]:
	var out: Array[float] = []
	if state != &"active":
		return out
	for i: int in count:
		var along: float = -_lead + _travelled() - length / 2.0 - i * _gap
		out.append(along if direction > 0 else lane_length - along)
	return out


## Something is on the lane within `margin` of this offset right now.
func danger(offset_along_lane: float, margin: float = 0.0) -> bool:
	for at: float in positions():
		if absf(offset_along_lane - at) <= length / 2.0 + margin:
			return true
	return false


func _announce() -> void:
	state = &"warning"
	pass_index += 1
	direction = 1 if kind == &"train" or pass_index % 2 == 0 else -1
	var late: bool = _total > 0.0 and _next_at >= _total - GameData.num("scooter_pair_last") - EPS
	count = 2 if kind == &"scooter" and late and pass_index % 3 == 2 else 1
	warned.emit()


func _travelled() -> float:
	return maxf(elapsed - _next_at, 0.0) * _speed


## From the front entering to the last tail leaving, both ends off the map.
func _distance() -> float:
	return lane_length + 2.0 * _lead + length + (count - 1) * _gap
