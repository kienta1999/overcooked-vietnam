class_name CookMarker extends Node3D
## Shows which of two cooks one person is playing: a fat arrow in the seat colour, edged in cream
## and dark, bobbing over the head and pointing down at it. Unshaded and drawn over the kitchen,
## so it reads by day, at night and in a blackout; station bars are still drawn over it.
## The origin is at the cook's feet.

## The tip at rest. Above the tallest hat or horn and above a carried dish.
const HEIGHT: float = 1.92
const BOB: float = 0.09
const BOB_SPEED: float = 4.6
const POP_TIME: float = 0.4
const CREAM := Color("fff6e0")
const EDGE := Color("2a1b1a")

static var _meshes: Dictionary = {}

var _arrow: MeshInstance3D
var _time: float = 0.0
var _pop: float = 0.0


func _init(color: Color = Color.WHITE) -> void:
	name = "CookMarker"
	_arrow = MeshInstance3D.new()
	_arrow.name = "Arrow"
	_arrow.mesh = _mesh(color)
	_arrow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# it moves every frame, not every physics tick
	_arrow.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_arrow)
	advance(0.0)


## A short bounce: drops in big and settles. Played on a switch.
func pop() -> void:
	_pop = POP_TIME
	advance(0.0)


func _process(delta: float) -> void:
	advance(delta)


## Steps the animation; also used by previews and tests.
func advance(delta: float) -> void:
	_time += delta
	_pop = maxf(_pop - delta, 0.0)
	var k: float = _pop / POP_TIME
	var wave: float = sin(_time * BOB_SPEED)
	# squashes a little at the bottom of each bob
	var squash: float = 0.05 * maxf(-wave, 0.0)
	var grow: float = 1.0 + 0.8 * k * k - 0.18 * k * sin((1.0 - k) * TAU)
	_arrow.scale = Vector3(grow * (1.0 + squash), grow * (1.0 - squash), grow)
	_arrow.position.y = HEIGHT + BOB * (0.5 + 0.5 * wave) + 0.22 * sin(k * PI)


## The arrow with its tip at the origin: dark edge, cream outline, colour and a small shine.
static func _mesh(color: Color) -> Mesh:
	var key: String = color.to_html()
	if _meshes.has(key):
		return _meshes[key]
	# the tone mapper washes colours out, so the seat colour goes in stronger
	var vivid := Color.from_hsv(color.h, minf(color.s * 1.3, 1.0), color.v)
	var core := PackedVector2Array([
		Vector2(0.0, 0.066), Vector2(0.185, 0.245), Vector2(0.080, 0.245), Vector2(0.080, 0.37),
		Vector2(-0.080, 0.37), Vector2(-0.080, 0.245), Vector2(-0.185, 0.245)])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_layer(st, core, 0.080, EDGE)
	_layer(st, core, 0.058, CREAM)
	_layer(st, core, 0.016, vivid)
	var shine := PackedVector2Array([Vector2(-0.062, 0.255), Vector2(-0.044, 0.255),
		Vector2(-0.044, 0.355), Vector2(-0.062, 0.355)])
	_layer(st, shine, 0.012, vivid.lerp(Color.WHITE, 0.5))

	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.albedo_color = Color(1.08, 1.08, 1.08)
	m.disable_fog = true
	m.no_depth_test = true
	# over the throw preview, under station bars and labels
	m.render_priority = 8
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale = true
	st.set_material(m)
	_meshes[key] = st.commit()
	return _meshes[key]


## The shape grown outward by `by` with round corners. Later layers are drawn over earlier ones.
static func _layer(st: SurfaceTool, shape: PackedVector2Array, by: float, color: Color) -> void:
	# offset_polygon rounds in whole-ish units: done a hundred times larger, the corners are smooth
	var big: PackedVector2Array = Transform2D().scaled(Vector2.ONE * 100.0) * shape
	var out: Array[PackedVector2Array] = Geometry2D.offset_polygon(big, by * 100.0, Geometry2D.JOIN_ROUND)
	var grown: PackedVector2Array = Transform2D().scaled(Vector2.ONE * 0.01) * (out[0] if not out.is_empty() else big)
	for i: int in Geometry2D.triangulate_polygon(grown):
		st.set_color(color)
		st.add_vertex(Vector3(grown[i].x, grown[i].y, 0.0))
