class_name BoatStation extends CounterStation
## A one-slot counter that shuttles between the two banks. It is only in the
## station grid while docked, so nothing can be put on or taken off on the way.

const BLINK_FOR: float = 1.0

## Water tile at the left bank and at the right bank.
var docks: Array[Vector2i] = []
## Bank it is at, or heading for: 0 left, 1 right.
var side: int = 0
var crossing: bool = false

var _dock_time: float = 0.0
var _cross_time: float = 0.0
var _left: float = 0.0
var _blink: MeshInstance3D


func setup_boat(p_session: GameSession, left: Vector2i, right: Vector2i, p_side: int, cfg: Dictionary) -> void:
	docks = [left, right]
	side = p_side
	_dock_time = float(cfg.dock)
	_cross_time = float(cfg.cross)
	_left = _dock_time
	setup(p_session, "boat", docks[side])
	name = "Boat_%d" % left.y
	position = _at(side)
	model.rotation.y = _heading(1 - side)
	_blink = WorldUI.make_frame(Color("ffc93c"), 0.94)
	_blink.position.y = top_height() + 0.04
	_blink.visible = false
	add_child(_blink)


func _make_model() -> Node3D:
	return HazardArt.make(&"boat", 0, 1.0)


func on_grab(player: Player) -> bool:
	return not crossing and super(player)


func tick(delta: float) -> void:
	_left -= delta
	if crossing:
		var done: float = clampf(1.0 - _left / _cross_time, 0.0, 1.0)
		position = _at(1 - side).lerp(_at(side), smoothstep(0.0, 1.0, done))
		if _left <= 0.0001:
			_arrive()
		return
	_blink.visible = _left <= BLINK_FOR and fmod(_left, 0.25) > 0.1
	if _left <= 0.0001:
		_depart()


func _depart() -> void:
	crossing = true
	_left = _cross_time
	_blink.visible = false
	session.station_grid.erase(tile)
	tile = Vector2i(-9, -9)
	side = 1 - side
	model.rotation.y = _heading(side)


func _arrive() -> void:
	crossing = false
	_left = _dock_time
	tile = docks[side]
	position = _at(side)
	session.station_grid[tile] = self
	session.sound(&"boat_dock", position)


func _at(bank: int) -> Vector3:
	return session.level.tile_position(docks[bank].x, docks[bank].y)


## Yaw of a boat heading for a bank.
func _heading(bank: int) -> float:
	return PI / 2.0 if bank == 1 else -PI / 2.0


func can_burn() -> bool:
	return false
