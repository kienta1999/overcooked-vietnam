class_name Hazards extends Node3D
## The lane of a level with a train or scooter: moves the models, warns and hits.

## Only the first passes of the scooter get a HUD banner; it is frequent.
const SCOOTER_BANNERS: int = 2
const SCOOTER_VARIANTS: int = 4
const LOOSE_RADIUS: float = 0.15

var session: GameSession
var lane: LaneHazard
var lane_tiles: Dictionary = {}
## True when the lane runs along Z (a column), false when along X (a row).
var vertical: bool = true
## World coordinate of the middle of the lane, across it, and half its width.
var center: float = 0.0
var half_width: float = 0.5

var _models: Array[Node3D] = []


func setup(p_session: GameSession) -> void:
	session = p_session
	name = "Hazards"
	var level: LevelConfig = session.level
	var cols: Dictionary = {}
	var rows: Dictionary = {}
	for row: int in level.size().y:
		for col: int in level.size().x:
			if level.layout[row][col] == "=":
				lane_tiles[Vector2i(col, row)] = true
				cols[col] = true
				rows[row] = true
	vertical = rows.size() > cols.size()
	var across: Array = cols.keys() if vertical else rows.keys()
	var first: Vector3 = level.tile_position(across.min(), across.min())
	var last: Vector3 = level.tile_position(across.max(), across.max())
	center = (first.x + last.x) / 2.0 if vertical else (first.z + last.z) / 2.0
	half_width = across.size() / 2.0
	lane = LaneHazard.new()
	lane.setup(level.hazard, float(level.size().y if vertical else level.size().x), session.players.size(), level.duration)
	lane.warned.connect(_on_warned)
	lane.started.connect(_on_started)
	lane.finished.connect(_on_finished)


## A pass is announced or running: the lane is not safe to be on.
func closed() -> bool:
	return lane.state != &"idle"


func on_lane(pos: Vector3, margin: float = 0.0) -> bool:
	return absf((pos.x if vertical else pos.z) - center) < half_width + margin


## Offset along the lane of a world position.
func along(pos: Vector3) -> float:
	return (pos.z if vertical else pos.x) + lane.lane_length / 2.0


## Closest floor tile off the lane, sideways before anything further along it.
## Tiles in `taken` are left out.
func safe_tile(pos: Vector3, taken: Array[Vector2i] = []) -> Vector2i:
	var level: LevelConfig = session.level
	var best := Vector2i(-1, -1)
	var best_cost: float = INF
	for row: int in level.size().y:
		for col: int in level.size().x:
			var t := Vector2i(col, row)
			if lane_tiles.has(t) or t in taken or not LevelValidator.is_floor(level.layout[row][col]):
				continue
			var to: Vector3 = level.tile_position(col, row) - pos
			var cost: float = absf(to.x if vertical else to.z) + 3.0 * absf(to.z if vertical else to.x)
			if cost < best_cost:
				best_cost = cost
				best = t
	return best


## Next tile on the shortest walk off the lane.
func escape_step(from: Vector2i) -> Vector2i:
	var level: LevelConfig = session.level
	var came: Dictionary = {from: from}
	var todo: Array[Vector2i] = [from]
	var i: int = 0
	while i < todo.size():
		var t: Vector2i = todo[i]
		i += 1
		if not lane_tiles.has(t):
			while came[t] != from and t != from:
				t = came[t]
			return t
		var sides: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]
		if not vertical:
			sides = [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]
		for d: Vector2i in sides:
			var n: Vector2i = t + d
			if not came.has(n) and n.x >= 0 and n.y >= 0 and n.x < level.size().x and n.y < level.size().y \
					and LevelValidator.is_floor(level.layout[n.y][n.x]):
				came[n] = t
				todo.append(n)
	return from


func tick(delta: float) -> void:
	lane.tick(delta)
	if lane.state != &"active":
		return
	_place_models()
	for p: Player in session.players:
		if p.can_be_hit() and on_lane(p.position) and lane.danger(along(p.position), Player.RADIUS):
			_hit(p)
	for i: int in range(session.loose.size() - 1, -1, -1):
		var l: LooseItem = session.loose[i]
		if on_lane(l.position) and lane.danger(along(l.position), LOOSE_RADIUS):
			session.sweep(l)


func _hit(p: Player) -> void:
	# Two cooks must never land on the same spot: they could not get apart again.
	var taken: Array[Vector2i] = []
	for q: Player in session.players:
		if q != p and q.stun_left > 0.0:
			taken.append(q.landing_tile())
	var safe: Vector2i = safe_tile(p.position, taken)
	var lost: RefCounted = p.knock_out(session.level.tile_position(safe.x, safe.y))
	# The vessel comes back dirty, so none is ever lost.
	if lost is DishState:
		session.dish_served((lost as DishState).vessel)
	elif lost is Extinguisher:
		session.fires.send_home()
	session.sound(&"hit", p.position)
	session.effect(&"poof", p.position + Vector3(0, 0.8, 0))
	if p.slot.device >= 0:
		PlayerManager.rumble(p.slot.device, 0.8, 0.8, 0.4)


func _place_models() -> void:
	var at: Array[float] = lane.positions()
	for i: int in _models.size():
		var a: float = at[i] - lane.lane_length / 2.0
		_models[i].position = Vector3(center, 0.0, a) if vertical else Vector3(a, 0.0, center)


func _banner() -> bool:
	return lane.kind == &"train" or lane.pass_index < SCOOTER_BANNERS


func _show_state() -> void:
	if session.environment.has_method(&"set_hazard"):
		session.environment.call(&"set_hazard", lane.state, lane.direction)


func _on_warned() -> void:
	session.sound(StringName("%s_horn" % lane.kind), Vector3.ZERO)
	_show_state()
	if _banner():
		session.event_warning.emit(lane.kind)


func _on_started() -> void:
	var yaw: float = 0.0 if lane.direction > 0 else PI
	if not vertical:
		yaw = lane.direction * PI / 2.0
	for i: int in lane.count:
		var variant: int = (lane.pass_index + i) % SCOOTER_VARIANTS if lane.kind == &"scooter" else 0
		var model: Node3D = HazardArt.make(lane.kind, variant, lane.length)
		model.rotation.y = yaw
		add_child(model)
		_models.append(model)
	_place_models()
	for model: Node3D in _models:
		model.reset_physics_interpolation()
	session.sound(StringName("%s_pass" % lane.kind), Vector3.ZERO)
	_show_state()
	if _banner():
		session.event_changed.emit(lane.kind, true)


func _on_finished() -> void:
	for model: Node3D in _models:
		model.queue_free()
	_models.clear()
	_show_state()
	if _banner():
		session.event_changed.emit(lane.kind, false)
