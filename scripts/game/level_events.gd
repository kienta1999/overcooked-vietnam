class_name LevelEvents extends RefCounted
## Timetable of the level's repeating events (leak, blackout).

signal warning(event_id: StringName)
signal changed(event_id: StringName, active: bool)

const EPS: float = 0.0001

var elapsed: float = 0.0
var _events: Array[Dictionary] = []


func setup(defs: Array) -> void:
	elapsed = 0.0
	_events.clear()
	for d: Dictionary in defs:
		_events.append({
			"id": StringName(String(d.id)),
			"every": float(d.every),
			"duration": float(d.duration),
			"warning": float(d.warning),
			"next": float(d.every),
			"left": 0.0,
			"warned": false,
		})


func is_active(event_id: StringName) -> bool:
	for e: Dictionary in _events:
		if e.id == event_id:
			return float(e.left) > 0.0
	return false


## One event out of turn, announced `warning_time` seconds ahead.
func call_once(event_id: StringName, warning_time: float, duration: float) -> void:
	_events.append({"id": event_id, "every": INF, "duration": duration, "warning": warning_time,
			"next": elapsed + warning_time, "left": 0.0, "warned": false})


## Ends whatever runs and forgets what was called.
func cancel() -> void:
	for e: Dictionary in _events:
		if float(e.left) > 0.0:
			e.left = 0.0
			changed.emit(e.id, false)
	_events.clear()


func tick(delta: float) -> void:
	elapsed += delta
	for e: Dictionary in _events:
		if float(e.left) > 0.0:
			e.left = float(e.left) - delta
			if float(e.left) <= EPS:
				e.left = 0.0
				changed.emit(e.id, false)
		if not bool(e.warned) and elapsed >= float(e.next) - float(e.warning) - EPS:
			e.warned = true
			warning.emit(e.id)
		if elapsed >= float(e.next) - EPS:
			e.next = float(e.next) + float(e.every)
			e.warned = false
			e.left = e.duration
			changed.emit(e.id, true)
