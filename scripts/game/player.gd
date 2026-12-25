class_name Player extends CharacterBody3D
## One cook. GameSession calls tick() so every player acts in a fixed order.

const RADIUS: float = 0.35
const HEIGHT: float = 1.4
const THROW_HEIGHT: float = 0.8
const COLORS: Array[Color] = [Color("ff5a4e"), Color("3d9bff"), Color("4fd06a"), Color("ffc93c")]

var slot: PlayerSlot
var input: PlayerInput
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
var _highlighted: Station = null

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


func setup(p_session: GameSession, p_slot: PlayerSlot, p_input: PlayerInput) -> void:
	session = p_session
	slot = p_slot
	input = p_input
	name = "Player%d" % slot.index
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	wall_min_slide_angle = 0.0
	var shape := CapsuleShape3D.new()
	shape.radius = RADIUS
	shape.height = HEIGHT
	var col := CollisionShape3D.new()
	col.shape = shape
	col.position.y = HEIGHT / 2.0
	add_child(col)
	visual = Visuals.character(slot.index)
	add_child(visual)
	add_child(input)
	_highlight = WorldUI.make_frame(COLORS[slot.index % COLORS.size()], 0.98 - 0.06 * (slot.index % 4))
	_highlight.visible = false
	_highlight.top_level = true
	_highlight.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_highlight)


func tick(delta: float) -> void:
	if stun_left > 0.0:
		_lie(delta)
		return
	grace_left = maxf(grace_left - delta, 0.0)
	_move(delta)
	_update_target()
	if input.consume_grab() and target != null:
		if target.on_grab(self):
			_update_target()
		else:
			session.deny(self)
	_interact(delta)


func can_be_hit() -> bool:
	return stun_left <= 0.0 and grace_left <= 0.0


## Hit by something on a lane: thrown to `to`, stunned, and whatever was carried
## is dropped. Returns it so the session can send a vessel back.
func knock_out(to: Vector3) -> RefCounted:
	var lost: RefCounted = held
	set_held(null)
	hits += 1
	stun_left = _stun_time
	grace_left = _grace_time
	_thrown_from = position
	_thrown_to = to
	dash_left = 0.0
	_knock_left = 0.0
	halt()
	target = null
	_highlighted = null
	if visual.has_method(&"play_hit"):
		visual.call(&"play_hit", _stun_time)
	return lost


func _lie(delta: float) -> void:
	stun_left -= delta
	if stun_left <= 0.0001:
		stun_left = 0.0
	input.clear()
	# A hop, since a counter may be in the way.
	var span: float = maxf(_thrown_from.distance_to(_thrown_to), 0.01)
	position = Vector3(position.x, 0.0, position.z).move_toward(_thrown_to, _throw_speed * delta)
	var done: float = 1.0 - Vector2(_thrown_to.x - position.x, _thrown_to.z - position.z).length() / span
	position.y = sin(clampf(done, 0.0, 1.0) * PI) * THROW_HEIGHT


## Stops moving, used when the level ends.
func halt() -> void:
	_own = Vector3.ZERO
	velocity = Vector3.ZERO
	visual.set_motion(0.0)
	visual.set_action(&"")
	action = &""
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
	dash_cooldown = maxf(dash_cooldown - delta, 0.0)
	if input.consume_dash() and dash_cooldown <= 0.0:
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
	if best != _highlighted:
		_highlighted = best
		_highlight.visible = best != null
		if best != null:
			_highlight.global_position = best.position + Vector3(0, best.top_height() + 0.02 + 0.002 * slot.index, 0)


func _interact(delta: float) -> void:
	var doing: StringName = &""
	if input.interact_held and target != null and held == null and target.claim(self):
		doing = target.on_interact(self, delta)
	if doing != action:
		action = doing
		visual.set_action(doing)
