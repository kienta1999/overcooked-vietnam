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


func _ready() -> void:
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
