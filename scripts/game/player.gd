class_name Player extends CharacterBody3D
## One cook. GameSession calls tick() so every player acts in a fixed order.

const RADIUS: float = 0.35
const HEIGHT: float = 1.4
const THROW_HEIGHT: float = 0.8
const LOOSE_REACH: float = 1.0
const LOOSE_CLOSE: float = 0.45
const COLORS: Array[Color] = [Color("ff5a4e"), Color("3d9bff"), Color("ffc93c"), Color("4fd06a")]

var slot: PlayerSlot
var input: PlayerInput
## Seat colour, highlight height and name: the slot's, except for the second cook of a duo.
var seat: int = 0
var look: int = 0
var held: RefCounted = null
var target: Station = null
var session: GameSession
var visual: CharacterVisual
var facing := Vector3(0, 0, 1)
var dash_left: float = 0.0
var dash_cooldown: float = 0.0
var action: StringName = &""
## Seconds left lying on the floor after being hit, then left in which nothing can hit again.
var stun_left: float = 0.0
## Holding the work button with an ingredient in hand: lining up a throw.
var aiming: bool = false
## Item on the floor that grab would pick up, else null.
var loose_target: LooseItem = null
var grace_left: float = 0.0
var hits: int = 0
var _thrown_from := Vector3.ZERO
var _thrown_to := Vector3.ZERO
var _own := Vector3.ZERO
var _knock := Vector3.ZERO
var _knock_start := Vector3.ZERO
var _knock_left: float = 0.0
var _bumped: Player = null
var _held_node: Node3D = null
var _held_key: String = ""
var _highlight: MeshInstance3D
var _highlighted: int = 0
var _marker: Node3D
var _work_was: bool = false
var _spray: Node3D = null

var _speed: float = GameData.num("speed")
var _accel: float = GameData.num("accel")
var _dash_speed: float = GameData.num("dash_speed")
var _dash_time: float = GameData.num("dash_time")
var _dash_cooldown_time: float = GameData.num("dash_cooldown")
var _bump_speed: float = GameData.num("bump_speed")
var _bump_time: float = GameData.num("bump_time")
var _wet_factor: float = GameData.num("wet_factor")
var _reach: float = GameData.num("reach")
var _reach_cos: float = cos(deg_to_rad(GameData.num("reach_angle")))
var _stun_time: float = GameData.num("hazard_stun")
var _grace_time: float = GameData.num("hazard_grace")
var _throw_speed: float = GameData.num("hazard_throw_speed")


func setup(p_session: GameSession, p_slot: PlayerSlot, p_input: PlayerInput, p_seat: int, p_look: int) -> void:
	session = p_session
	slot = p_slot
	input = p_input
	seat = p_seat
	look = p_look
	name = "Player%d" % seat
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	wall_min_slide_angle = 0.0
	var shape := CapsuleShape3D.new()
	shape.radius = RADIUS
	shape.height = HEIGHT
	var col := CollisionShape3D.new()
	col.shape = shape
	col.position.y = HEIGHT / 2.0
	add_child(col)
	visual = Visuals.character(look, seat)
	add_child(visual)
	add_child(input)
	_highlight = WorldUI.make_frame(COLORS[seat % COLORS.size()], 0.98 - 0.06 * (seat % 4))
	_highlight.visible = false
	_highlight.top_level = true
	_highlight.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_highlight)
	_marker = ThrowArt.marker(COLORS[seat % COLORS.size()])
	_marker.visible = false
	_marker.top_level = true
	_marker.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_marker)


func tick(delta: float) -> void:
	if stun_left > 0.0:
		_lie(delta)
		return
	grace_left = maxf(grace_left - delta, 0.0)
	# Only a fresh press aims: a button still held from chopping does nothing.
	var pressed: bool = input.interact_held and not _work_was
	_work_was = input.interact_held
	if pressed and not aiming and held is ItemState:
		_set_aiming(true)
	_move(delta)
	_update_target()
	if input.consume_grab():
		cancel_aim()
		_grab()
	if aiming:
		_aim()
	_interact(delta)


## The player turns to the other cook of a duo: this one stops where it is.
func leave_behind() -> void:
	cancel_aim()
	dash_left = 0.0
	_own = Vector3.ZERO
	_forget_highlight()


## The player takes this cook over. A work button still held from the other cook is no
## fresh press, so it never lines up a throw.
func take_over() -> void:
	_work_was = true
	_forget_highlight()


## The highlight is redrawn, or not, by the next tick.
func _forget_highlight() -> void:
	_highlight.visible = false
	_highlighted = 0


## The direction a throw would take now, with the aim help.
func aim_direction() -> Vector3:
	return ThrowSolver.aim(session, self, facing).dir


## Free to take an ingredient out of the air: nothing in hand and not busy chopping or washing.
func can_catch() -> bool:
	return held == null and stun_left <= 0.0 and action == &""


func catch_item(item: ItemState) -> void:
	set_held(item)
	if visual.has_method(&"play_catch"):
		visual.call(&"play_catch")
	if slot.device >= 0:
		PlayerManager.rumble(slot.device, 0.4, 0.2, 0.1)


func cancel_aim() -> void:
	if aiming:
		_set_aiming(false)


func _set_aiming(on: bool) -> void:
	aiming = on
	if on:
		dash_left = 0.0
	else:
		_marker.call(&"hide_path")
	if visual.has_method(&"set_aiming"):
		visual.call(&"set_aiming", on)


func _grab() -> void:
	var done: bool = false
	if loose_target != null:
		session.pick_up(self, loose_target)
		done = true
	elif target != null:
		# Nothing on a burning station can be used, but the extinguisher can be rescued.
		var usable: bool = not target.burning or (held == null and target.held is Extinguisher)
		done = usable and target.on_grab(self)
		if not done:
			session.deny(self)
	if done:
		_update_target()


## Shows where the item would land, and throws it when the button is let go.
func _aim() -> void:
	var item: ItemState = held as ItemState
	# A pad that dropped out has not let go of anything.
	if item == null or not slot.connected:
		cancel_aim()
		return
	var dir: Vector3 = aim_direction()
	var land: Dictionary = ThrowSolver.solve(session, position, dir, item, 0.0)
	if input.interact_held:
		_preview(dir, land)
		return
	cancel_aim()
	if land.kind == &"none":
		session.deny(self)
		return
	facing = dir
	visual.rotation.y = atan2(facing.x, facing.z)
	set_held(null)
	session.launch(item, self, dir)
	if visual.has_method(&"play_throw"):
		visual.call(&"play_throw")


func _preview(dir: Vector3, land: Dictionary) -> void:
	var kind: StringName = land.kind
	var to: Vector3 = land.at
	var distance: float = land.distance
	if kind == &"station":
		to.y = (land.station as Station).top_height()
		if land.station is TrashStation:
			kind = &"lost"
	var taken: Dictionary = ThrowSolver.catcher(session, position, dir, land, self) if kind != &"none" else {}
	if not taken.is_empty():
		kind = &"player"
		to = (taken.player as Player).position
		distance = maxf(Vector2(to.x - position.x, to.z - position.z).length(), 0.1)
	var from := Vector3(position.x, ThrowSolver.HAND_HEIGHT, position.z) + dir * 0.35
	if _marker.has_method(&"set_peak"):
		_marker.call(&"set_peak", ThrowSolver.peak(session, position, dir, 0.0, from.y, distance, to.y))
	_marker.call(&"show_path", from, to, kind)


func _notification(what: int) -> void:
	# The button may have been let go while the game was paused: that is not a throw.
	if what == NOTIFICATION_UNPAUSED:
		cancel_aim()


func can_be_hit() -> bool:
	return stun_left <= 0.0 and grace_left <= 0.0


## Hit by something on a lane: thrown to `to`, stunned, and whatever was carried
## is dropped. Returns it so the session can send a vessel back.
func knock_out(to: Vector3) -> RefCounted:
	var lost: RefCounted = held
	set_held(null)
	hits += 1
	stun_left = _stun_time
	cancel_aim()
	grace_left = _grace_time
	_thrown_from = position
	_thrown_to = to
	dash_left = 0.0
	_knock_left = 0.0
	halt()
	target = null
	loose_target = null
	_highlighted = 0
	if visual.has_method(&"play_hit"):
		visual.call(&"play_hit", _stun_time)
	return lost


## Where a cook that was hit comes down.
func landing_tile() -> Vector2i:
	return session.tile_at(_thrown_to)


func _lie(delta: float) -> void:
	stun_left -= delta
	if stun_left <= 0.0001:
		stun_left = 0.0
	_work_was = input.interact_held
	input.clear()
	# A hop, since a counter may be in the way.
	var span: float = maxf(_thrown_from.distance_to(_thrown_to), 0.01)
	position = Vector3(position.x, 0.0, position.z).move_toward(_thrown_to, _throw_speed * delta)
	var done: float = 1.0 - Vector2(_thrown_to.x - position.x, _thrown_to.z - position.z).length() / span
	position.y = sin(clampf(done, 0.0, 1.0) * PI) * THROW_HEIGHT


## Puts a cook that is in the air after a hit down at once.
func settle() -> void:
	if stun_left > 0.0:
		position = _thrown_to


## Stops moving, used when the level ends.
func halt() -> void:
	cancel_aim()
	_own = Vector3.ZERO
	velocity = Vector3.ZERO
	visual.set_motion(0.0)
	_set_action(&"")
	_highlight.visible = false


func bump(push: Vector3) -> void:
	if stun_left > 0.0:
		return
	_knock_start = push
	_knock_left = _bump_time
	if slot.device >= 0:
		PlayerManager.rumble(slot.device, 0.5, 0.3, 0.15)


func set_held(value: RefCounted) -> void:
	held = value
	refresh_held()


## Rebuilds the model in hand only when what it shows has changed.
func refresh_held() -> void:
	var key: String = Station.visual_key(held)
	if key == _held_key:
		return
	_held_key = key
	if _held_node != null:
		_held_node.queue_free()
		_held_node = null
	if held != null:
		_held_node = Station.make_visual(held)
		visual.hand.add_child(_held_node)
		_held_node.reset_physics_interpolation()
	visual.set_carrying(held != null)


func _move(delta: float) -> void:
	var wish := Vector3(input.move.x, 0.0, input.move.y).limit_length(1.0)
	if wish.length_squared() > 0.0001:
		facing = wish.normalized()
	# A cook lining up a throw only turns.
	if aiming:
		wish = Vector3.ZERO
		_own = Vector3.ZERO
	dash_cooldown = maxf(dash_cooldown - delta, 0.0)
	var spraying: bool = _wants_spray()
	if spraying:
		dash_left = 0.0
	if input.consume_dash() and not aiming and not spraying and dash_cooldown <= 0.0:
		dash_left = _dash_time
		dash_cooldown = _dash_cooldown_time
		_bumped = null
		visual.play_dash()
		session.effect(&"dash", position)
		session.sound(&"dash", position)

	var grip: float = _wet_factor if session.is_wet(position) else 1.0
	var dashing: bool = dash_left > 0.0
	if dashing:
		dash_left -= delta
		_own = facing * _dash_speed
		if dash_left <= 0.0:
			_own = facing * _speed
	else:
		_own = _own.move_toward(wish * _speed, _accel * grip * delta)

	_knock = Vector3.ZERO
	if _knock_left > 0.0:
		_knock = _knock_start * (_knock_left / _bump_time)
		_knock_left -= delta

	velocity = _own + _knock
	move_and_slide()
	if dashing:
		for i: int in get_slide_collision_count():
			var other: Player = get_slide_collision(i).get_collider() as Player
			if other != null and other != _bumped:
				_bumped = other
				other.bump(facing * _bump_speed)
				session.sound(&"bump", position)
	else:
		_own = velocity - _knock
		_own.y = 0.0
	position.y = 0.0
	visual.rotation.y = lerp_angle(visual.rotation.y, atan2(facing.x, facing.z), minf(delta * 20.0, 1.0))
	visual.set_motion(clampf(Vector2(velocity.x, velocity.z).length() / _speed, 0.0, 1.0))


## Nearest station within reach and inside the cone in front.
func _update_target() -> void:
	var best: Station = null
	var best_dist: float = _reach
	var here: Vector2i = session.tile_at(position)
	for dy: int in range(-1, 2):
		for dx: int in range(-1, 2):
			var s: Station = session.station_at(here + Vector2i(dx, dy))
			if s == null:
				continue
			var to := Vector3(s.position.x - position.x, 0.0, s.position.z - position.z)
			var d: float = to.length()
			if d > best_dist or d < 0.001 or facing.dot(to / d) < _reach_cos:
				continue
			best = s
			best_dist = d
	target = best
	loose_target = _nearest_loose(best_dist if best != null else INF)
	var mark: Node3D = loose_target if loose_target != null else best
	var id: int = 0 if mark == null else mark.get_instance_id()
	if id != _highlighted:
		_highlighted = id
		_highlight.visible = mark != null and not input.parked
		if mark != null:
			var y: float = 0.0 if loose_target != null else best.top_height()
			_highlight.scale = Vector3.ONE * (0.55 if loose_target != null else 1.0)
			_highlight.global_position = mark.position + Vector3(0, y + 0.02 + 0.002 * seat, 0)


## With empty hands, an item on the floor close ahead, or right at the feet, if it is
## nearer than the targeted station.
func _nearest_loose(nearer_than: float) -> LooseItem:
	if held != null:
		return null
	var out: LooseItem = null
	var best: float = nearer_than
	for item: LooseItem in session.loose:
		var to := Vector3(item.position.x - position.x, 0.0, item.position.z - position.z)
		var d: float = to.length()
		var ahead: bool = d <= LOOSE_REACH and (d < 0.001 or facing.dot(to / d) >= _reach_cos)
		if d < best and (ahead or d <= LOOSE_CLOSE):
			out = item
			best = d
	return out


func _wants_spray() -> bool:
	return input.interact_held and held is Extinguisher


func _interact(delta: float) -> void:
	var doing: StringName = &""
	if _wants_spray():
		doing = &"spray"
		session.fires.spray(self, delta)
	elif input.interact_held and target != null and not target.burning and held == null and target.claim(self):
		doing = target.on_interact(self, delta)
	_set_action(doing)


func _set_action(doing: StringName) -> void:
	if doing == action:
		return
	action = doing
	visual.set_action(doing)
	if doing == &"spray" and _spray == null:
		_spray = FireArt.spray()
		visual.add_child(_spray)
		_spray.reset_physics_interpolation()
	if _spray != null:
		_spray.call(&"set_active", doing == &"spray")
