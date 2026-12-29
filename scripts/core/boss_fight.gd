class_name BossFight extends RefCounted
## The rules of a boss level: how many dishes are wanted, which course each ticket belongs
## to, and the one conductor that warns and lands the boss's attacks. No nodes.

signal course_changed(course: int)
signal warned(attack: StringName)
signal struck(attack: StringName)
signal over(attack: StringName)

const EPS: float = 0.0001
const SLAM_RADIUS: float = 1.1
## Tickets come one after the other, this far apart.
const ARRIVAL: float = 1.0
## The breath of an angry boss is warned this long after an order ran out.
const ANGER_DELAY: float = 1.0
## No attack is warned this long after a new course, nor this close to the end.
const CALM: float = 5.0
const QUIET_END: float = 3.0
## Breath is not used while this many stations burn already.
const BREATH_LIMIT: int = 3
const ATTACKS: Array[StringName] = [&"slam", &"leak", &"blackout", &"train", &"scooter", &"breath"]

## Seconds of warning, and seconds from the blow until the attack is over. The lane passes
## are filled in by whoever owns the lane.
var warnings: Dictionary = {&"slam": 2.0, &"leak": 2.0, &"blackout": 2.0, &"train": 3.0, &"scooter": 2.0, &"breath": 2.5}
var lasts: Dictionary = {&"slam": 0.6, &"leak": 14.0, &"blackout": 8.0, &"train": 2.0, &"scooter": 3.0, &"breath": 0.0}

var need: int = 0
var fed: int = 0
var course: int = 0
## Dishes fed at which each course begins.
var starts: Array[int] = [0, 0, 0]
var open: int = 0
## &"" or the attack that is warned or running.
var attack: StringName = &""
var won: bool = false
## Stations on fire, kept up to date by whoever owns the fires.
var burning: int = 0

var _courses: Array = []
var _players: int = 1
var _solo_gap: float = 1.0
var _star_left: Array = []
## Tickets handed out for the first time, and the courses of those that ran out.
var _issued: int = 0
var _again: Array[int] = []
var _angry: bool = false
var _struck: bool = false
var _left: float = 0.0
var _wait: float = 0.0
var _calm: float = 0.0
var _next: int = 0


func setup(cfg: Dictionary, players: int) -> void:
	_players = clampi(players, 1, 4)
	need = int(cfg.need[_players - 1])
	open = int(cfg.open[_players - 1])
	_star_left = cfg.star_left[_players - 1]
	_courses = cfg.courses
	_solo_gap = float(cfg.solo_gap) if _players == 1 else 1.0
	_wait = float(cfg.first_attack)
	warnings[&"slam"] = float(_courses[0].slam_warning)
	starts = [0, 0, 0]
	var share: float = 0.0
	for i: int in range(1, 3):
		share += float(_courses[i - 1].share)
		starts[i] = roundi(need * share + EPS)


func course_of(dish: int) -> int:
	return 2 if dish >= starts[2] else (1 if dish >= starts[1] else 0)


## Recipe weights of a course.
func dishes_of(which: int) -> Dictionary:
	return _courses[which].dishes


## Tickets that should hang at the pass: never more than the dishes still missing.
func wanted_open() -> int:
	return mini(open, need - fed)


## The course of the ticket being created now.
func take_ticket() -> int:
	if not _again.is_empty():
		return _again.pop_front()
	_issued += 1
	return course_of(_issued - 1)


## An order ran out: its place is taken by another of the same course, and the boss is angry.
func expired(which: int) -> void:
	_again.append(which)
	if not _angry:
		_angry = true
		if attack == &"":
			_wait = ANGER_DELAY


func feed() -> void:
	fed += 1
	if fed >= need:
		won = true
		return
	var now: int = course_of(fed)
	if now > course:
		course = now
		warnings[&"slam"] = float(_courses[course].slam_warning)
		_next = 0
		_calm = CALM
		course_changed.emit(course)


func slams() -> int:
	return mini(int(_courses[course].slams), _players)


func breath_targets() -> int:
	return 2 if course == 2 and _players >= 2 else 1


func gap() -> float:
	return float(_courses[course].gap) * _solo_gap


func star_left() -> Array[int]:
	var out: Array[int] = []
	for t: Variant in _star_left:
		out.append(int(t))
	return out


func stars(left: float) -> int:
	if not won:
		return 0
	var n: int = 0
	for t: int in star_left():
		if left >= t - EPS:
			n += 1
	return n


func tick(delta: float, time_left: float) -> void:
	if won:
		return
	_calm = maxf(_calm - delta, 0.0)
	if attack == &"":
		_wait = maxf(_wait - delta, 0.0)
		if _wait <= EPS and _calm <= EPS and time_left > QUIET_END:
			_warn()
		return
	_left -= delta
	if _left > EPS:
		return
	if not _struck:
		_struck = true
		_left = float(lasts[attack])
		struck.emit(attack)
		if _left > EPS:
			return
	_end()


func _warn() -> void:
	var next: StringName = &""
	if _angry:
		_angry = false
		if burning >= BREATH_LIMIT:
			_wait = gap()
			return
		next = &"breath"
	else:
		var list: Array = _courses[course].attacks
		for i: int in list.size():
			var candidate := StringName(String(list[_next % list.size()]))
			_next += 1
			if candidate != &"breath" or burning < BREATH_LIMIT:
				next = candidate
				break
		if next == &"":
			_wait = gap()
			return
	attack = next
	_struck = false
	_left = float(warnings[attack])
	warned.emit(attack)


func _end() -> void:
	var done: StringName = attack
	attack = &""
	_wait = 0.0 if _angry else gap()
	over.emit(done)
