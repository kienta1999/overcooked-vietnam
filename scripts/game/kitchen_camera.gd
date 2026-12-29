class_name KitchenCamera extends Camera3D
## Fixed perspective camera that frames the whole kitchen and leaves room at the
## top of the screen for the order tickets.

const PITCH_DEG: float = 55.0
const FOV_DEG: float = 32.0
## Share of the screen height or width kept free on each side.
const TOP_MARGIN: float = 0.19
const BOTTOM_MARGIN: float = 0.05
const SIDE_MARGIN: float = 0.03
const PROP_HEIGHT: float = 1.6

## Half the width and the height of the boss behind the kitchen.
const CROWN := Vector2(2.4, 3.4)

var _size := Vector2i(1, 1)
var _crown: Array[Vector3] = []
var _shake_amount: float = 0.0
var _shake_time: float = 0.0
var _shake_left: float = 0.0


## `seat` is where a boss sits; it has to be in the picture too.
func setup(tiles: Vector2i, seat: Vector3 = Vector3.INF) -> void:
	_size = tiles
	_crown.clear()
	if seat != Vector3.INF:
		for side: float in [-CROWN.x, CROWN.x]:
			_crown.append(seat + Vector3(side, CROWN.y, 0.0))
	fov = FOV_DEG
	keep_aspect = Camera3D.KEEP_HEIGHT
	rotation_degrees = Vector3(-PITCH_DEG, 0, 0)
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


## A short jolt of up to `amount` metres that only moves the picture: the camera stays put, so
## everything that projects through its transform is unchanged.
func shake(amount: float = 0.12, seconds: float = 0.25) -> void:
	_shake_amount = amount
	_shake_time = maxf(seconds, 0.01)
	_shake_left = _shake_time
	set_process(true)


func _process(delta: float) -> void:
	_shake_left = maxf(_shake_left - delta, 0.0)
	var k: float = _shake_left / _shake_time if _shake_time > 0.0 else 0.0
	var t: float = (_shake_time - _shake_left) * 75.0
	h_offset = sin(t * 1.3) * _shake_amount * k * 0.6
	v_offset = -cos(t) * _shake_amount * k
	if _shake_left <= 0.0:
		set_process(false)


func _ready() -> void:
	set_process(false)
	get_viewport().size_changed.connect(frame)
	current = true
	frame()


func frame() -> void:
	var screen: Vector2 = get_viewport().get_visible_rect().size
	position = solve(_size, screen.x / screen.y, _crown)


## Smallest distance (and vertical shift) at which every corner of the kitchen
## box lands inside the margins.
static func solve(tiles: Vector2i, aspect: float, crown: Array[Vector3] = []) -> Vector3:
	var view := Basis.from_euler(Vector3(deg_to_rad(-PITCH_DEG), 0, 0))
	var right: Vector3 = view.x
	var up: Vector3 = view.y
	var forward: Vector3 = -view.z
	var tan_v: float = tan(deg_to_rad(FOV_DEG) / 2.0)
	var top: float = tan_v * (1.0 - 2.0 * TOP_MARGIN)
	var bottom: float = tan_v * (1.0 - 2.0 * BOTTOM_MARGIN)
	var side: float = tan_v * aspect * (1.0 - 2.0 * SIDE_MARGIN)
	var hx: float = tiles.x / 2.0
	var hz: float = tiles.y / 2.0
	var points: Array[Vector3] = crown.duplicate()
	for x: float in [-hx, hx]:
		for z: float in [-hz, hz]:
			points.append(Vector3(x, 0.0, z))
			points.append(Vector3(x, PROP_HEIGHT if z < 0.0 else 0.9, z))
	var dist: float = 0.0
	for a: Vector3 in points:
		for b: Vector3 in points:
			var ya: float = a.dot(up)
			var yb: float = b.dot(up)
			dist = maxf(dist, (ya - yb - top * a.dot(forward) - bottom * b.dot(forward)) / (top + bottom))
			var xa: float = a.dot(right)
			var xb: float = b.dot(right)
			dist = maxf(dist, (xa - xb - side * a.dot(forward) - side * b.dot(forward)) / (2.0 * side))
	var low: float = -INF
	var high: float = INF
	for p: Vector3 in points:
		var depth: float = p.dot(forward) + dist
		low = maxf(low, p.dot(up) - top * depth)
		high = minf(high, p.dot(up) + bottom * depth)
	return -forward * dist + up * (low + high) / 2.0
