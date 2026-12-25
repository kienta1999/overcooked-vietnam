class_name FlyingItem extends Node3D
## A thrown ingredient on its way. GameSession steps it and decides how the flight ends.

const SPIN: float = 9.0
const MIN_BOUNCE: float = 0.3
const BOUNCE_HEIGHT: float = 0.4

var item: ItemState
var from: Vector3
var dir: Vector3
var thrower: Player
var flown: float = 0.0
var visual: Node3D

var _speed: float = GameData.num("throw_speed")
## The arc being flown: from (_d0, _y0) to (_d1, _y1) with _top extra height in the middle.
var _d0: float = 0.0
var _y0: float = ThrowSolver.HAND_HEIGHT
var _d1: float = -1.0
var _y1: float = 0.0
var _top: float = 0.0
## Set when nothing ahead takes the item any more: it bounces back to this landing.
var _back: Dictionary = {}
var _back_from := Vector3.ZERO
var _back_time: float = 0.0
var _back_left: float = 0.0


func setup(p_item: ItemState, p_from: Vector3, p_dir: Vector3, p_thrower: Player) -> void:
	item = p_item
	from = Vector3(p_from.x, 0.0, p_from.z)
	dir = p_dir
	thrower = p_thrower
	position = Vector3(from.x, ThrowSolver.HAND_HEIGHT, from.z)
	visual = Station.make_visual(item)
	add_child(visual)


## Moves on by one tick. The landing is worked out again from the distance flown, so a
## counter that filled up meanwhile is flown over. Returns the solver's answer once the
## item is down, else {}.
func step(session: GameSession, delta: float) -> Dictionary:
	if not _back.is_empty():
		return _bounce(delta)
	var land: Dictionary = ThrowSolver.solve(session, from, dir, item, flown)
	var end: float = land.distance
	if end < flown - _speed * delta:
		_back = land
		_back_from = position
		_back_time = maxf((flown - end) / _speed, MIN_BOUNCE)
		_back_left = _back_time
		return _bounce(delta)
	var y1: float = 0.0
	if land.kind == &"station":
		y1 = (land.station as Station).top_height()
	if not is_equal_approx(end, _d1) or not is_equal_approx(y1, _y1):
		# The landing moved: a new arc from where the item is now.
		_d0 = flown
		_y0 = position.y
		_d1 = end
		_y1 = y1
		_top = ThrowSolver.peak(session, from, dir, _d0, _y0, _d1, _y1)
	flown += _speed * delta
	if flown >= end:
		position = Vector3((land.at as Vector3).x, y1, (land.at as Vector3).z)
		return land
	var s: float = clampf((flown - _d0) / maxf(_d1 - _d0, 0.001), 0.0, 1.0)
	var at: Vector3 = from + dir * flown
	if land.kind == &"station":
		# Turn in towards the middle of the station on the way down.
		var off: Vector3 = (land.at as Vector3) - (from + dir * end)
		at += Vector3(off.x, 0.0, off.z) * s
	position = Vector3(at.x, ThrowSolver.height(_y0, _y1, _top, s), at.z)
	visual.rotation += Vector3(SPIN * 0.4, SPIN, 0.0) * delta
	return {}


## Where the item is over the floor, for whoever wants to catch it.
func over() -> Vector3:
	if not _back.is_empty():
		return Vector3(position.x, 0.0, position.z)
	return from + dir * (flown if _d1 < 0.0 else minf(flown, _d1))


func _bounce(delta: float) -> Dictionary:
	_back_left -= delta
	var to: Vector3 = _back.at
	if _back_left <= 0.0001:
		position = to
		return _back
	var s: float = 1.0 - _back_left / _back_time
	position = _back_from.lerp(to, s)
	position.y = ThrowSolver.height(_back_from.y, 0.0, BOUNCE_HEIGHT, s)
	return {}
