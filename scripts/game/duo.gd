class_name Duo extends RefCounted
## One person with two cooks. The one left behind stands still but finishes the work it was
## doing. Switching happens here, in the physics step, never while input events are handed out.

signal switched(active: Player)

var active: Player
var resting: Player
var switches: int = 0

var _session: GameSession
var _markers: Dictionary = {}
## What the resting cook is working at, and on what: it never goes on to the next thing.
var _station: Station = null
var _thing: RefCounted = null


func setup(session: GameSession, first: Player, second: Player) -> void:
	_session = session
	active = first
	resting = second
	resting.input.parked = true
	for p: Player in [first, second]:
		var marker: Node3D = Visuals.cook_marker(Player.COLORS[p.seat % Player.COLORS.size()])
		marker.visible = p == active
		p.add_child(marker)
		_markers[p] = marker


## Once per tick, before the cooks act.
func tick() -> void:
	if resting.input.keep_working and not _still_working():
		resting.input.keep_working = false
	if active.input.consume_switch():
		switch_cook()


func switch_cook() -> void:
	if _session.phase != GameSession.Phase.PLAYING:
		return
	var left: Player = active
	active = resting
	resting = left
	switches += 1

	left.input.keep_working = left.action != &"" and left.action != &"spray"
	_station = left.target if left.input.keep_working else null
	_thing = null if _station == null else _station.held
	left.input.parked = true
	left.input.clear()
	left.leave_behind()

	# Its own work button stops here; whatever the player holds is read next.
	if active.input.keep_working:
		active.input.interact_held = false
	active.input.keep_working = false
	active.input.parked = false
	active.input.clear()
	active.take_over()

	(_markers[left] as Node3D).visible = false
	var marker: Node3D = _markers[active]
	marker.visible = true
	marker.call(&"pop")
	_session.sound(&"switch", active.position)
	switched.emit(active)


func _still_working() -> bool:
	return resting.action != &"" and resting.target == _station and _station != null and _station.held == _thing
