class_name ThrowMarker extends Node3D
## Preview of a throw: a dotted arc from the cook's hand and a mark where the item comes down.
## Everything is unshaded, edged in dark and white, and drawn over the world, so it reads on
## light tiles, wet streets, water and in a blackout. Positions are global.

const DOTS: int = 10
## A `from` lower than this is the cook's feet: the arc then starts at hand height, a little ahead.
const FEET_Y: float = 0.5
const HAND_Y: float = 1.1
const START_AHEAD: float = 0.35
## Height of the arc's end above the floor when a friend is going to catch.
const CATCH_Y: float = 0.85
const COUNTER_Y: float = 0.9
const RED := Color("ff2f26")
const EDGE := Color("17121a")
const RIM := Color("fffaf0")
const SEGMENTS: int = 36

static var _meshes: Dictionary = {}
static var _materials: Dictionary = {}

var _dots: Array[MeshInstance3D] = []
var _mark: MeshInstance3D
var _cross: MeshInstance3D
var _color: Color
var _dot_own: Mesh
var _dot_lost: Mesh
var _ring_own: Mesh
var _ring_player: Mesh
var _ring_lost: Mesh
var _peak: float = -1.0
var _from := Vector3.ZERO
var _to := Vector3.ZERO
var _lift: float = 0.0
var _kind: StringName = &"none"
var _time: float = 0.0


func _init(color: Color = Color.WHITE) -> void:
	name = "ThrowMarker"
	_color = _vivid(color)
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	# looked up once: show_path is called every tick and must not allocate
	_dot_own = _dot_mesh(_color)
	_dot_lost = _cross_mesh(0.62)
	_ring_own = _ring_mesh(_color)
	_ring_player = _player_mesh(_color)
	_ring_lost = _lost_mesh()
	for i: int in DOTS:
		_dots.append(_instance(_dot_own))
	_mark = _instance(_ring_own)
	_cross = _instance(_cross_mesh())
	hide_path()


## Extra height in the middle of the arc, so the dots follow the real flight. Call before
## show_path; without it the marker picks a height of its own.
func set_peak(top: float) -> void:
	_peak = top


## `from` is the hand (or the cook's feet). kind: &"floor", &"station" (to.y is the top of the
## counter), &"player" (to is the friend's feet), &"lost" (water: crosses instead of dots) or &"none" (too short: only
## a small cross in front of the cook).
func show_path(from: Vector3, to: Vector3, kind: StringName) -> void:
	_kind = kind
	visible = true
	set_process(true)
	var way := Vector3(to.x - from.x, 0.0, to.z - from.z)
	var far: float = way.length()
	var ahead: Vector3 = way / far if far > 0.001 else Vector3.ZERO
	var throws: bool = kind != &"none"
	_cross.visible = not throws
	_mark.visible = throws
	for dot: MeshInstance3D in _dots:
		dot.visible = throws
	if not throws:
		var near: Vector3 = _in_front(from, ahead, far)
		_cross.position = Vector3(near.x, HAND_Y - 0.2, near.z)
		return

	_from = from
	if from.y < FEET_Y:
		_from = Vector3(from.x, HAND_Y, from.z) + ahead * minf(START_AHEAD, far * 0.3)
	_to = to
	var ground: float = to.y
	match kind:
		&"station":
			# a station's own position lies on the floor, inside the counter
			if ground < 0.05:
				ground = COUNTER_Y
			_to.y = ground
		&"player":
			_to.y = ground + CATCH_Y
	_lift = _peak if _peak >= 0.0 else clampf(0.15 + far * 0.13, 0.25, 0.85)

	for dot: MeshInstance3D in _dots:
		dot.mesh = _dot_lost if kind == &"lost" else _dot_own
	match kind:
		&"lost":
			_mark.mesh = _ring_lost
		&"player":
			_mark.mesh = _ring_player
		_:
			_mark.mesh = _ring_own
	_mark.position = Vector3(to.x, ground + 0.035, to.z)
	_place()


## Where the cross of a refused throw goes. With the hand as `from`, `to` can lie behind it,
## so the way the cook faces is read from the cook the marker hangs under.
func _in_front(from: Vector3, ahead: Vector3, far: float) -> Vector3:
	var cook := get_parent() as Node3D
	if from.y >= FEET_Y and cook != null:
		var reach := Vector3(from.x - cook.global_position.x, 0.0, from.z - cook.global_position.z)
		if reach.length() > 0.05 and reach.length() < 0.7:
			return cook.global_position + reach.normalized() * 0.75
		return from
	return from + ahead * clampf(far, 0.55, 0.8)


func hide_path() -> void:
	visible = false
	set_process(false)


func _process(delta: float) -> void:
	_time += delta
	_place()


## Runs the dots along the arc and lets the mark throb.
func _place() -> void:
	if _kind == &"none":
		return
	var run: float = fposmod(_time * 1.8, 1.0)
	for i: int in DOTS:
		var t: float = (i + run) / (DOTS + 0.5)
		var at: Vector3 = _from.lerp(_to, t)
		at.y += 4.0 * _lift * t * (1.0 - t)
		_dots[i].position = at
		# grow out of the hand, then stay a steady size
		_dots[i].scale = Vector3.ONE * lerpf(0.55, 1.05, minf(t * 2.5, 1.0))
	var beat: float = 1.0 + 0.07 * sin(_time * 7.0)
	_mark.scale = Vector3(beat, 1.0, beat)


func _instance(mesh: Mesh) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


## The tone mapper washes colours out, so the player's colour goes in stronger.
static func _vivid(color: Color) -> Color:
	return Color.from_hsv(color.h, minf(color.s * 1.3, 1.0), color.v, color.a)


## Flat colour over everything; `order` decides what lies on what.
static func _material(order: int, billboard: bool) -> StandardMaterial3D:
	var key: int = order * 2 + int(billboard)
	if _materials.has(key):
		return _materials[key]
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	# makes up for the filmic tone mapping, so the colours stay bright
	m.albedo_color = Color(1.08, 1.08, 1.08)
	m.disable_fog = true
	m.no_depth_test = true
	m.render_priority = order
	if billboard:
		m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		m.billboard_keep_scale = true
	_materials[key] = m
	return m


static func _dot_mesh(color: Color) -> Mesh:
	var key: String = "dot" + color.to_html()
	if not _meshes.has(key):
		var st := _begin()
		_annulus(st, 0.0, 0.11, EDGE, true)
		_annulus(st, 0.0, 0.085, RIM, true)
		_annulus(st, 0.0, 0.055, color, true)
		_meshes[key] = _commit(st, 6, true)
	return _meshes[key]


## Band with the player's colour between a white and two dark lines, and a centre spot.
static func _band(st: SurfaceTool, outer: float, color: Color) -> void:
	_annulus(st, outer - 0.2, outer, EDGE)
	_annulus(st, outer - 0.17, outer - 0.035, RIM)
	_annulus(st, outer - 0.17, outer - 0.085, color)


static func _ring_mesh(color: Color) -> Mesh:
	var key: String = "ring" + color.to_html()
	if not _meshes.has(key):
		var st := _begin()
		_band(st, 0.45, color)
		_annulus(st, 0.0, 0.1, EDGE)
		_annulus(st, 0.0, 0.07, RIM)
		_annulus(st, 0.0, 0.045, color)
		_meshes[key] = _commit(st, 5, false)
	return _meshes[key]


## Wide ring around the friend, with four arrowheads pointing in.
static func _player_mesh(color: Color) -> Mesh:
	var key: String = "player" + color.to_html()
	if not _meshes.has(key):
		var st := _begin()
		_band(st, 0.62, color)
		for k: int in 4:
			var out := Vector3(sin(TAU * k / 4.0 + PI / 4.0), 0.0, cos(TAU * k / 4.0 + PI / 4.0))
			var side := Vector3(out.z, 0.0, -out.x)
			_triangle(st, out * 0.54, out * 0.9 + side * 0.22, out * 0.9 - side * 0.22, EDGE)
			_triangle(st, out * 0.61, out * 0.85 + side * 0.14, out * 0.85 - side * 0.14, color)
		_meshes[key] = _commit(st, 5, false)
	return _meshes[key]


## A dark pad with a fat cross: the shape has to tell it from the ring of the red player.
static func _lost_mesh() -> Mesh:
	if not _meshes.has("lost"):
		var st := _begin()
		_annulus(st, 0.0, 0.52, RIM)
		_annulus(st, 0.0, 0.48, EDGE)
		var diagonal := Vector3(1.0, 0.0, 1.0).normalized() * 0.31
		var other := Vector3(diagonal.x, 0.0, -diagonal.z)
		for layer: Array in [[0.13, RIM], [0.095, RED]]:
			_bar(st, -diagonal, diagonal, layer[0], layer[1])
			_bar(st, -other, other, layer[0], layer[1])
		_meshes["lost"] = _commit(st, 5, false)
	return _meshes["lost"]


static func _cross_mesh(size: float = 1.0) -> Mesh:
	var key: String = "cross%.2f" % size
	if not _meshes.has(key):
		var st := _begin()
		var a := Vector3(0.13, 0.13, 0.0) * size
		var b := Vector3(0.13, -0.13, 0.0) * size
		for layer: Array in [[0.09, EDGE], [0.066, RIM], [0.04, RED]]:
			_bar(st, -a, a, layer[0] * size, layer[1], true)
			_bar(st, -b, b, layer[0] * size, layer[1], true)
		_meshes[key] = _commit(st, 6, true)
	return _meshes[key]


static func _begin() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st


static func _commit(st: SurfaceTool, order: int, billboard: bool) -> Mesh:
	st.set_material(_material(order, billboard))
	return st.commit()


static func _triangle(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, color: Color) -> void:
	for v: Vector3 in [a, b, c]:
		st.set_color(color)
		st.add_vertex(v)


## Ring or disc (inner 0), lying flat or standing upright for the billboards.
static func _annulus(st: SurfaceTool, inner: float, outer: float, color: Color, upright: bool = false) -> void:
	for k: int in SEGMENTS:
		var a: float = TAU * k / SEGMENTS
		var b: float = TAU * (k + 1) / SEGMENTS
		var u := Vector3(cos(a), 0.0, sin(a)) if not upright else Vector3(cos(a), sin(a), 0.0)
		var v := Vector3(cos(b), 0.0, sin(b)) if not upright else Vector3(cos(b), sin(b), 0.0)
		_triangle(st, u * outer, v * outer, v * inner, color)
		if inner > 0.0:
			_triangle(st, u * outer, v * inner, u * inner, color)


## Stroke from a to b with its ends lengthened by half its width.
static func _bar(st: SurfaceTool, a: Vector3, b: Vector3, half: float, color: Color, upright: bool = false) -> void:
	var along: Vector3 = (b - a).normalized()
	var side: Vector3 = along.cross(Vector3.BACK if upright else Vector3.UP).normalized() * half
	var p: Vector3 = a - along * (half - 0.036)
	var q: Vector3 = b + along * (half - 0.036)
	_triangle(st, p + side, q + side, q - side, color)
	_triangle(st, p + side, q - side, p - side, color)
