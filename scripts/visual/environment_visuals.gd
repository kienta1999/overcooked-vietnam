class_name EnvironmentVisuals extends RefCounted
## Floor, street dressing, lights and sky settings for the levels.
## The five Xuyên Việt levels are dressed by EnvironmentXuyenViet.
## All static decor is merged into a few meshes. Decor stays outside the playable grid.

const MATTE := 0
const SATIN := 1
const METAL := 2
const GLOW := 3
const WET := 4

const THEMES: Dictionary = {
	"pho_sang": {
		"sky": "#bfe0ee", "ambient": "#dfe6f2", "ambient_energy": 0.45,
		"sun": "#ffe6bd", "sun_energy": 1.05, "sun_angle": Vector3(-46, -38, 0),
		"floor": ["#d9bd92", "#c29068"], "grout": "#8a6a4c", "ground": ["#978b80", "#8d8177"],
		"lamp": "#ffc98a",
	},
	"xe_banh_mi": {
		"sky": "#cfe8f0", "ambient": "#e2e8f4", "ambient_energy": 0.47,
		"sun": "#fff0d0", "sun_energy": 1.05, "sun_angle": Vector3(-52, 34, 0),
		"floor": ["#c08f5a", "#b07f4c"], "grout": "#86593a", "ground": ["#928b85", "#87807b"],
		"lamp": "#ffd29a",
	},
	"cho_dem": {
		"sky": "#1b2142", "ambient": "#8b90cc", "ambient_energy": 0.62,
		"sun": "#ffd9a8", "sun_energy": 0.85, "sun_angle": Vector3(-55, 24, 0),
		"floor": ["#c59a72", "#b88c66"], "grout": "#6e4f3d", "ground": ["#514c63", "#47425a"],
		"lamp": "#ffb35c",
	},
	"pho_den_long": {
		"sky": "#46325c", "ambient": "#b79ac4", "ambient_energy": 0.6,
		"sun": "#ffc58a", "sun_energy": 0.95, "sun_angle": Vector3(-44, -30, 0),
		"floor": ["#d8a878", "#c98f66"], "grout": "#86573f", "ground": ["#8d6d66", "#7f615d"],
		"lamp": "#ff9a50",
	},
	"mua_mua": {
		"sky": "#27384f", "ambient": "#94aacb", "ambient_energy": 0.66,
		"sun": "#cfdcff", "sun_energy": 0.72, "sun_angle": Vector3(-58, 30, 0),
		"floor": ["#c9b79c", "#b4a18a"], "grout": "#6f6457", "ground": ["#4a5468", "#434d60"],
		"lamp": "#ffbe70",
	},
	"ha_noi": {
		"sky": "#c3ccd0", "ambient": "#d5dde4", "ambient_energy": 0.56,
		"sun": "#e9eef2", "sun_energy": 0.72, "sun_angle": Vector3(-50, -28, 0),
		"floor": ["#c8ad8c", "#b59577"], "grout": "#776455", "ground": ["#8f918c", "#868984"],
		"lamp": "#ffc98a", "fog": {"color": "#c5ced2", "begin": 20.0, "end": 26.5, "density": 0.48},
	},
	"hue": {
		"sky": "#f3cf8e", "ambient": "#e6d8e2", "ambient_energy": 0.47,
		"sun": "#ffd292", "sun_energy": 1.0, "sun_angle": Vector3(-46, -42, 0),
		"floor": ["#cca381", "#bb9072"], "grout": "#7d5a46", "ground": ["#9c897a", "#928072"],
		"lamp": "#ffc066", "fog": {"color": "#eec58e", "begin": 20.5, "end": 29.0, "density": 0.34},
	},
	"da_nang": {
		"sky": "#aee0f2", "ambient": "#d4e8fa", "ambient_energy": 0.46,
		"sun": "#fff2d8", "sun_energy": 0.92, "sun_angle": Vector3(-62, 28, 0),
		"floor": ["#c4976a", "#b3855a"], "grout": "#7a593e", "ground": ["#cdb585", "#c7ae7e"],
		"lamp": "#ffd9a0", "fog": {"color": "#bfe4f0", "begin": 21.0, "end": 30.0, "density": 0.3},
	},
	"hoi_an": {
		"sky": "#2e4468", "ambient": "#a3acd0", "ambient_energy": 0.68,
		"sun": "#ffb478", "sun_energy": 0.9, "sun_angle": Vector3(-44, -48, 0),
		"floor": ["#c6a386", "#b59276"], "grout": "#6e5648", "ground": ["#716266", "#675a60"],
		"lamp": "#ffa448", "fog": {"color": "#4a5478", "begin": 21.0, "end": 29.0, "density": 0.35},
	},
	"sai_gon": {
		"sky": "#121633", "ambient": "#9290c8", "ambient_energy": 0.62,
		"sun": "#ffd8d0", "sun_energy": 0.7, "sun_angle": Vector3(-58, -18, 0),
		"floor": ["#c4a08c", "#b29080"], "grout": "#604c4e", "ground": ["#363a55", "#31344e"],
		"lamp": "#ffb866",
	},
	"chan_tinh": {
		"sky": "#151b3a", "ambient": "#8f96cf", "ambient_energy": 0.63,
		"sun": "#f7dcc0", "sun_energy": 0.88, "sun_angle": Vector3(-56, 22, 0),
		"floor": ["#c59a72", "#b88c66"], "grout": "#6b4d3e", "ground": ["#4b4a5e", "#434256"],
		"lamp": "#ffab55", "fog": {"color": "#3a4678", "begin": 27.0, "end": 36.0, "density": 0.55},
	},
}

var _root: EnvironmentArt
var _solid := MeshMerger.new()
var _flat := MeshMerger.new()
var _lit: ShaderMaterial
var _rng := RandomNumberGenerator.new()
var _hx: float
var _hz: float
var _theme: Dictionary
var _lane: Dictionary


static func make(level: LevelConfig) -> Node3D:
	var b := EnvironmentVisuals.new()
	return b._build(level)


static func make_environment(sky: Color, ambient: Color, ambient_energy: float) -> Environment:
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = ambient
	e.ambient_light_energy = ambient_energy
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_exposure = 0.92
	e.tonemap_white = 1.6
	e.ssao_enabled = true
	e.ssao_radius = 0.55
	e.ssao_intensity = 2.2
	e.ssao_power = 1.4
	e.glow_enabled = true
	e.glow_intensity = 0.55
	e.glow_strength = 0.9
	e.glow_bloom = 0.0
	e.glow_hdr_threshold = 1.6
	e.glow_hdr_luminance_cap = 3.0
	e.adjustment_enabled = true
	e.adjustment_saturation = 1.14
	e.adjustment_contrast = 1.05
	return e


## Perspective camera (FOV 32, pitch 55) that keeps the kitchen in frame with room at the top.
static func frame_camera(cam: Camera3D, level: LevelConfig, aspect: float = 16.0 / 9.0) -> void:
	var hx: float = level.size().x / 2.0
	var hz: float = level.size().y / 2.0
	cam.fov = 32.0
	var back := Vector3(0.0, sin(deg_to_rad(55.0)), cos(deg_to_rad(55.0)))
	var basis := Basis(Vector3.RIGHT, deg_to_rad(-55.0))
	var t_v: float = tan(deg_to_rad(16.0))
	var t_h: float = t_v * aspect
	var points: Array[Vector3] = []
	for x: float in [-hx - 0.25, hx + 0.25]:
		for z: float in [-hz, hz]:
			points.append(Vector3(x, 0.0, z))
			points.append(Vector3(x, 1.2, z))
	var dist: float = 6.0
	var target := Vector3.ZERO
	while dist < 60.0:
		var lo: float = -6.0
		var hi: float = 6.0
		var top: float = 0.0
		var bottom: float = 0.0
		var wide: float = 0.0
		for i: int in 24:
			target.z = (lo + hi) * 0.5
			top = -10.0
			bottom = 10.0
			wide = 0.0
			var pos: Vector3 = target + back * dist
			for p: Vector3 in points:
				var v: Vector3 = basis.inverse() * (p - pos)
				top = maxf(top, v.y / (-v.z * t_v))
				bottom = minf(bottom, v.y / (-v.z * t_v))
				wide = maxf(wide, absf(v.x / (-v.z * t_h)))
			# keep the kitchen centred between -0.94 and +0.60 of the half height
			if (top + bottom) * 0.5 > -0.17:
				hi = target.z
			else:
				lo = target.z
		if wide <= 0.95 and top <= 0.60 and bottom >= -0.94:
			break
		dist += 0.1
	cam.transform = Transform3D(basis, target + back * dist)


func _build(level: LevelConfig) -> Node3D:
	_theme = THEMES.get(level.id, THEMES.pho_sang)
	_rng.seed = level.id.hash()
	_hx = level.size().x / 2.0
	_hz = level.size().y / 2.0
	_root = EnvironmentArt.new()
	_root.name = "Environment"
	_lit = ArtLib.material(1.5).duplicate() as ShaderMaterial
	_root.lamp_material = _lit
	_lane = HazardVisuals.lanes(level)
	_lights()
	_floor(level)
	_root.hazard_signs = HazardVisuals.ground(self, level, _lane)
	if _root.hazard_signs != null:
		_root.add_child(_root.hazard_signs)
	match level.id:
		"xe_banh_mi":
			_cart_level()
		"cho_dem":
			_night_market()
		"pho_den_long":
			_lantern_street()
		"mua_mua":
			_rain_level(level)
		"chan_tinh":
			EnvironmentChanTinh.new().build(self, level)
		"ha_noi", "hue", "da_nang", "hoi_an", "sai_gon":
			EnvironmentXuyenViet.new().build(self, level.id)
		_:
			_pho_shop()
	_root.add_child(_flat.build("Ground", false))
	_root.add_child(_solid.build("Decor"))
	_root.remember_lighting()
	return _root


func _lights() -> void:
	var we := WorldEnvironment.new()
	_root.env = make_environment(Color(_theme.sky), Color(_theme.ambient), _theme.ambient_energy)
	if _theme.has("fog"):
		# depth fog that starts behind the kitchen: the background turns soft, the food stays crisp
		var fog: Dictionary = _theme.fog
		_root.env.fog_enabled = true
		_root.env.fog_mode = Environment.FOG_MODE_DEPTH
		_root.env.fog_light_color = Color(fog.color)
		_root.env.fog_depth_begin = fog.begin
		_root.env.fog_depth_end = fog.end
		_root.env.fog_density = fog.density
		_root.env.fog_sky_affect = 0.0
	we.environment = _root.env
	_root.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = _theme.sun_angle
	sun.light_color = Color(_theme.sun)
	sun.light_energy = _theme.sun_energy
	sun.light_specular = 0.35
	sun.shadow_enabled = true
	sun.shadow_blur = 1.6
	sun.shadow_opacity = 0.82
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 40.0
	_root.sun = sun
	_root.add_child(sun)


func _lamp(at: Vector3, energy: float, reach: float, color: Color = Color.TRANSPARENT) -> void:
	if _root.lamps.size() >= 4:
		return
	var l := OmniLight3D.new()
	l.position = at
	l.light_color = Color(_theme.lamp) if color.a == 0.0 else color
	l.light_energy = energy
	l.omni_range = reach
	l.omni_attenuation = 1.4
	l.shadow_enabled = false
	_root.lamps.append(l)
	_root.add_child(l)


# ---- geometry helpers -------------------------------------------------------

func _raw(merger: MeshMerger, arrays: Array, xform: Transform3D, color: Color, kind: int, mat: Material) -> void:
	var count: int = (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	var colors := PackedColorArray()
	colors.resize(count)
	colors.fill(color)
	var uvs := PackedVector2Array()
	uvs.resize(count)
	uvs.fill(Vector2(kind, 0))
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_TANGENT] = null
	merger.add_arrays(arrays, xform, mat)


## Box centred at `at`.
func _box(at: Vector3, size: Vector3, color: Color, kind: int = MATTE, yaw: float = 0.0, pitch: float = 0.0) -> void:
	var m := BoxMesh.new()
	m.size = size
	var basis := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch)
	_raw(_solid, m.get_mesh_arrays(), Transform3D(basis, at), color, kind, ArtLib.material())


## Thin rod between two points (wires, strings, posts).
func _rod(a: Vector3, b: Vector3, radius: float, color: Color, sides: int = 5) -> void:
	var m := CylinderMesh.new()
	m.top_radius = radius
	m.bottom_radius = radius
	m.height = a.distance_to(b)
	m.radial_segments = sides
	m.rings = 0
	var y: Vector3 = (b - a).normalized()
	var x: Vector3 = y.cross(Vector3.BACK if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	_raw(_solid, m.get_mesh_arrays(), Transform3D(Basis(x, y, x.cross(y)), (a + b) * 0.5), color, MATTE, ArtLib.material())


## Flat tiled rectangle with grout underneath.
func _tiles(x0: float, x1: float, z0: float, z1: float, y: float, size: Vector2, colors: Array, grout: Color,
		kind: int = MATTE, gap: float = 0.025, stagger: bool = false) -> void:
	_quad(Rect2(x0, z0, x1 - x0, z1 - z0), y - 0.004, grout, kind)
	var row: int = 0
	var z: float = z0
	while z < z1 - 0.01:
		var x: float = x0 - (size.x * 0.5 if stagger and row % 2 == 1 else 0.0)
		var col: int = 0
		while x < x1 - 0.01:
			var a: float = maxf(x, x0) + gap * 0.5
			var b: float = minf(x + size.x, x1) - gap * 0.5
			var c := Color(colors[(row + col) % colors.size()])
			c = c.lightened(_rng.randf() * 0.05) if _rng.randf() < 0.5 else c.darkened(_rng.randf() * 0.05)
			if b > a:
				_quad(Rect2(a, z + gap * 0.5, b - a, minf(size.y, z1 - z) - gap), y, c, kind)
			x += size.x
			col += 1
		z += size.y
		row += 1


func _quad(r: Rect2, y: float, color: Color, kind: int) -> void:
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([
		Vector3(r.position.x, y, r.position.y), Vector3(r.end.x, y, r.position.y),
		Vector3(r.end.x, y, r.end.y), Vector3(r.position.x, y, r.end.y)])
	arrays[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP])
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	_raw(_flat, arrays, Transform3D.IDENTITY, color, kind, ArtLib.material())


## Flat ellipse (puddle, rug, pool of light).
func _disc(at: Vector3, rx: float, rz: float, color: Color, kind: int, merger: MeshMerger = null) -> void:
	var verts := PackedVector3Array([at])
	var normals := PackedVector3Array([Vector3.UP])
	var idx := PackedInt32Array()
	var n: int = 18
	var wobble: float = _rng.randf() * TAU
	for i: int in n:
		var a: float = TAU * i / n
		var k: float = 1.0 + 0.16 * sin(a * 3.0 + wobble) + 0.08 * sin(a * 5.0)
		verts.append(at + Vector3(cos(a) * rx * k, 0, sin(a) * rz * k))
		normals.append(Vector3.UP)
		idx.append_array([0, 1 + i, 1 + (i + 1) % n])
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = idx
	_raw(_flat if merger == null else merger, arrays, Transform3D.IDENTITY, color, kind, ArtLib.material())


## Place a generated prop. Its glowing parts follow the blackout.
func _put(name: String, at: Vector3, yaw_deg: float = 0.0, scale: float = 1.0) -> void:
	var prop: Node3D = ArtLib.model("decor/%s" % name, _lit)
	var basis := Basis(Vector3.UP, deg_to_rad(yaw_deg)).scaled(Vector3.ONE * scale)
	_solid.add(prop, Transform3D(basis, at))
	prop.free()


func _floor(level: LevelConfig) -> void:
	# wide ground so no empty space shows at any screen edge
	var g: Array = _theme.ground
	var wet: int = WET if level.id == "mua_mua" else MATTE
	_tiles(-_hx - 14.0, _hx + 14.0, -_hz - 11.0, _hz + 8.0, -0.02, Vector2(1.6, 0.8), g,
			Color(g[0]).darkened(0.22), wet, 0.03, true)
	# the kitchen floor and its kerb stop at a lane or the river
	var xs: Array[Vector2] = _split(-_hx, _hx, _lane.get("rail", _lane.get("river", Vector2.ZERO)))
	var zs: Array[Vector2] = _split(-_hz, _hz, _lane.get("street", Vector2.ZERO))
	for x: Vector2 in xs:
		for z: Vector2 in zs:
			_tiles(x.x, x.y, z.x, z.y, 0.0, Vector2(1.0, 1.0), _theme.floor, Color(_theme.grout),
					SATIN if level.id == "mua_mua" else MATTE, 0.035)
	# raised kerb around the kitchen
	var trim := Color(_theme.grout).lightened(0.12)
	for s: float in [-1.0, 1.0]:
		for z: Vector2 in _split(-_hz - 0.17, _hz + 0.17, _lane.get("street", Vector2.ZERO)):
			_box(Vector3(s * (_hx + 0.09), 0.0, (z.x + z.y) * 0.5), Vector3(0.16, 0.08, z.y - z.x), trim, SATIN)
		for x: Vector2 in _split(-_hx - 0.01, _hx + 0.01, _lane.get("rail", _lane.get("river", Vector2.ZERO))):
			_box(Vector3((x.x + x.y) * 0.5, 0.0, s * (_hz + 0.09)), Vector3(x.y - x.x, 0.08, 0.16), trim, SATIN)


## The range a..b without the gap; a zero gap leaves it whole.
func _split(a: float, b: float, gap: Vector2) -> Array[Vector2]:
	var out: Array[Vector2] = []
	if gap == Vector2.ZERO:
		out.append(Vector2(a, b))
		return out
	if gap.x > a:
		out.append(Vector2(a, gap.x))
	if gap.y < b:
		out.append(Vector2(gap.y, b))
	return out


## A shop wall running along x at depth z, with plinth and cornice.
func _wall(x0: float, x1: float, z: float, height: float, color: Color, plinth: Color) -> void:
	var w: float = x1 - x0
	var cx: float = (x0 + x1) * 0.5
	_box(Vector3(cx, height * 0.5, z - 0.2), Vector3(w, height, 0.4), color)
	_box(Vector3(cx, 0.22, z + 0.02), Vector3(w, 0.44, 0.06), plinth)
	_box(Vector3(cx, height + 0.06, z - 0.16), Vector3(w + 0.1, 0.16, 0.56), plinth.lightened(0.15), SATIN)
	var x: float = x0
	while x <= x1 + 0.01:
		_box(Vector3(x, height * 0.5, z + 0.03), Vector3(0.22, height, 0.1), color.darkened(0.14))
		x += w / maxf(roundf(w / 4.0), 1.0)


## Tiled roof sloping away behind a wall, so nothing empty shows above the shopfronts.
func _roof(x0: float, x1: float, z: float, height: float, color: Color) -> void:
	var cx: float = (x0 + x1) * 0.5
	_box(Vector3(cx, height - 0.02, z - 2.6), Vector3(x1 - x0, 0.1, 4.8), color.darkened(0.25), MATTE, 0.0, 0.14)
	var x: float = x0
	while x < x1:
		_rod(Vector3(x, height + 0.34, z - 0.2), Vector3(x, height + 0.98, z - 4.9), 0.085, color, 5)
		x += 0.36


## Sagging line of bulbs or lanterns.
func _string(a: Vector3, b: Vector3, items: Array, spacing: float, sag: float, item_scale: float = 1.0) -> void:
	var n: int = maxi(int(a.distance_to(b) / spacing), 2)
	var prev: Vector3 = a
	for i: int in range(1, n + 1):
		var t: float = float(i) / n
		var p: Vector3 = a.lerp(b, t) + Vector3.DOWN * sag * 4.0 * t * (1.0 - t)
		_rod(prev, p, 0.012, Color("#24222a"), 3)
		if i < n:
			_put(items[(i - 1) % items.size()], p, _rng.randf() * 360.0, item_scale)
		prev = p


func _table_group(at: Vector3, stool: String) -> void:
	_put("table_set", at, _rng.randf() * 90.0)
	for a: float in [0.4, 2.3, 4.4]:
		_put(stool, at + Vector3(cos(a), 0, sin(a)) * 0.72, rad_to_deg(-a))


# ---- level themes -----------------------------------------------------------

func _pho_shop() -> void:
	var z: float = -_hz - 1.15
	var wall := Color("#e9b65c")
	_wall(-_hx - 9.0, _hx + 9.0, z, 2.5, wall, Color("#3f7d6e"))
	_roof(-_hx - 9.0, _hx + 9.0, z, 2.55, Color("#b4553a"))
	_put("door", Vector3(0, -0.12, z + 0.06), 0.0, 0.95)
	_put("sign_pho_long", Vector3(0, 1.93, z + 0.22))
	for s: float in [-1.0, 1.0]:
		_put("window", Vector3(s * 2.9, 0.95, z + 0.08))
		_put("awning_red", Vector3(s * 2.9, 1.72, z + 0.02), 0.0, 0.7)
		_put("sign_pho", Vector3(s * (_hx + 0.3), 1.35, z + 0.2), 0.0, 0.9)
		_put("window", Vector3(s * (_hx + 2.6), 0.95, z + 0.08))
		_put("lantern0", Vector3(s * 1.35, 1.95, z + 0.35), 0.0, 0.85)
		_put("plant_bush" if s < 0 else "plant_flower", Vector3(s * 1.1, 0, z + 0.55))
	_put("jars", Vector3(-_hx + 0.7, 0, z + 0.45))
	_put("crates", Vector3(_hx - 0.8, 0, z + 0.5))
	_table_group(Vector3(-_hx - 1.55, 0, -1.6), "stool_red")
	_table_group(Vector3(-_hx - 1.9, 0, 1.3), "stool_blue")
	_table_group(Vector3(_hx + 1.65, 0, 0.9), "stool_red")
	_put("scooter", Vector3(_hx + 1.7, 0, -1.7), -68.0)
	_put("plant_banana", Vector3(-_hx - 3.2, 0, -_hz - 0.4), 0.0, 1.1)
	_put("plant_banana", Vector3(_hx + 3.3, 0, 2.2))
	_put("bamboo", Vector3(_hx + 3.0, 0, -0.8), 90.0)
	_put("bamboo", Vector3(-_hx - 3.6, 0, 0.6), 90.0)
	for s: float in [-1.0, 1.0]:
		_put("plant_yellow" if s < 0 else "plant_bush", Vector3(s * (_hx + 0.7), 0, _hz + 0.35))
		_put("plant_flower", Vector3(s * (_hx - 1.0), 0, _hz + 0.85), 0.0, 0.8)
		_put("stool_red", Vector3(s * 1.7, 0, _hz + 0.95), s * 25.0)
		_put("pole", Vector3(s * (_hx + 0.75), 0, -_hz - 0.75))
	for k: int in 3:
		var y: float = 3.3 - k * 0.17
		_rod(Vector3(-_hx - 0.75, y, -_hz - 0.75), Vector3(0, y - 0.45, -_hz - 0.9), 0.01, Color("#22232a"), 3)
		_rod(Vector3(0, y - 0.45, -_hz - 0.9), Vector3(_hx + 0.75, y, -_hz - 0.75), 0.01, Color("#22232a"), 3)
	_lamp(Vector3(0, 2.2, -_hz - 0.6), 0.9, 4.5)


func _cart_level() -> void:
	var z: float = -_hz - 1.9
	# pavement row of house fronts
	var x: float = -_hx - 9.0
	var paints: Array = ["#8fc4b4", "#f0c46a", "#e8a08a", "#b9d2e6", "#f3e2b4"]
	var i: int = 0
	while x < _hx + 9.0:
		_wall(x, x + 3.6, z - 0.15 * (i % 2), 2.3, Color(paints[i % paints.size()]), Color("#6d5a50"))
		if i % 2 == 0:
			_put("window", Vector3(x + 1.8, 1.1, z + 0.08))
		else:
			_put("door", Vector3(x + 1.8, 0, z - 0.09), 0.0, 0.95)
			_put("awning_green", Vector3(x + 1.8, 2.02, z - 0.05), 0.0, 0.85)
		x += 3.6
		i += 1
	_roof(-_hx - 9.0, _hx + 9.0, z - 0.2, 2.35, Color("#a85a42"))
	# the cart itself: wheels, handle, frame and the bread cabinet at the back
	for s: float in [-1.0, 1.0]:
		for wz: float in [-_hz * 0.55, _hz * 0.55]:
			_put("wheel", Vector3(s * (_hx + 0.3), 0, wz), 0.0, 1.05)
		_box(Vector3(s * (_hx + 0.16), 0.3, 0), Vector3(0.14, 0.14, _hz * 2 + 0.3), Color("#8f4a2a"), SATIN)
		_put("parasol" if s < 0 else "parasol_blue", Vector3(s * (_hx + 1.25), 0, -_hz - 0.25))
	for hz_off: float in [-0.8, 0.8]:
		_rod(Vector3(-_hx - 0.2, 0.62, hz_off), Vector3(-_hx - 1.05, 0.95, hz_off), 0.045, Color("#cfd6da"), 8)
	_rod(Vector3(-_hx - 1.05, 0.95, -0.95), Vector3(-_hx - 1.05, 0.95, 0.95), 0.055, Color("#d94a3a"), 8)
	_put("glass_case", Vector3(0, 0, -_hz - 0.55))
	for s: float in [-1.0, 1.0]:
		_rod(Vector3(s * 1.42, 0.9, -_hz - 0.75), Vector3(s * 1.42, 2.0, -_hz - 0.75), 0.04, Color("#cfd6da"), 8)
	_put("sign_banhmi", Vector3(0, 1.98, -_hz - 0.68), 0.0, 0.95)
	_put("sign_caphe", Vector3(_hx - 0.9, 1.35, z + 0.25), 0.0, 0.85)
	_put("jars", Vector3(-_hx + 0.9, 0, -_hz - 0.75))
	_put("crates", Vector3(_hx - 0.8, 0, -_hz - 0.75))
	_table_group(Vector3(-_hx - 2.4, 0, 1.2), "stool_blue")
	_table_group(Vector3(_hx + 2.1, 0, 0.6), "stool_red")
	_put("scooter_red", Vector3(_hx + 3.6, 0, -1.3), -50.0)
	_put("plant_banana", Vector3(-_hx - 3.0, 0, -_hz - 0.6), 0.0, 1.1)
	_put("plant_flower", Vector3(-_hx - 1.2, 0, _hz + 0.4))
	_put("plant_bush", Vector3(_hx + 1.2, 0, _hz + 0.4))
	_put("bamboo", Vector3(_hx + 3.8, 0, 1.8), 90.0)
	_put("pole", Vector3(-_hx - 3.9, 0, -0.6))
	# kerb and road on the near side
	var road_z: float = _hz + 1.05
	_box(Vector3(0, -0.01, road_z), Vector3(_hx * 2 + 28.0, 0.09, 0.18), Color("#e6dccb"))
	_quad(Rect2(-_hx - 14.0, road_z + 0.09, _hx * 2 + 28.0, 7.0), -0.012, Color("#565660"), MATTE)
	var lx: float = -_hx - 10.0
	while lx < _hx + 10.0:
		_quad(Rect2(lx, road_z + 1.25, 1.1, 0.14), -0.008, Color("#f3d36a"), MATTE)
		lx += 2.2
	_lamp(Vector3(0, 2.0, -_hz - 0.3), 0.7, 4.0)


func _night_market() -> void:
	# stone path through the middle, running out of the kitchen both ways
	for seg: Vector2 in [Vector2(-_hz - 9.0, -_hz - 0.2), Vector2(_hz + 0.2, _hz + 7.0)]:
		_tiles(-1.6, 1.6, seg.x, seg.y, -0.012, Vector2(0.8, 0.55), ["#a89b96", "#978b8a"], Color("#4b4252"),
				MATTE, 0.05, true)
	_tiles(-1.0, 1.0, -_hz + 1.0, _hz - 1.0, 0.004, Vector2(0.66, 0.5), ["#b7a9a0", "#a89a95"], Color("#635560"),
			MATTE, 0.05, true)
	var z: float = -_hz - 1.35
	var stalls: Array = ["stall_red", "stall_blue", "stall_green"]
	var x: float = -_hx - 5.5
	var i: int = 0
	while x <= _hx + 5.6:
		if absf(x) > 2.0:
			_put(stalls[i % 3], Vector3(x, 0, z - _rng.randf() * 0.2), _rng.randf_range(-4, 4), 0.92)
		x += 2.25
		i += 1
	x = -_hx - 6.6
	while x <= _hx + 6.7:
		if absf(x) > 2.3:
			_put(stalls[i % 3], Vector3(x, 0, z - 2.6 - _rng.randf() * 0.3), _rng.randf_range(-6, 6), 0.9)
		x += 2.4
		i += 1
	_string(Vector3(-_hx - 6.0, 2.5, z - 1.5), Vector3(-1.8, 2.4, z - 1.5), ["lantern0", "lantern1", "lantern5"], 0.9, 0.3, 0.6)
	_string(Vector3(1.8, 2.4, z - 1.5), Vector3(_hx + 6.0, 2.5, z - 1.5), ["lantern0", "lantern1", "lantern5"], 0.9, 0.3, 0.6)
	for s: float in [-1.0, 1.0]:
		_rod(Vector3(s * 1.75, 0, -_hz - 0.9), Vector3(s * 1.75, 2.5, -_hz - 0.9), 0.07, Color("#8f2f27"), 8)
		_put("lantern0", Vector3(s * 1.75, 2.0, -_hz - 0.66), 0.0, 0.9)
		var px: float = s * (_hx + 1.0)
		for pz: float in [-_hz - 0.6, 0.2, _hz + 0.4]:
			_rod(Vector3(px, 0, pz), Vector3(px, 2.35 if pz < 0 else 1.7, pz), 0.045, Color("#70432a"), 7)
		_string(Vector3(px, 2.3, -_hz - 0.6), Vector3(px, 1.7, 0.2), ["bulb"], 0.55, 0.22)
		_string(Vector3(px, 1.7, 0.2), Vector3(px, 1.65, _hz + 0.4), ["bulb"], 0.55, 0.22)
		_string(Vector3(px, 2.3, -_hz - 0.6), Vector3(s * 1.75, 2.45, -_hz - 0.9), ["bulb"], 0.55, 0.3)
		_put(stalls[0 if s < 0 else 1], Vector3(s * (_hx + 2.4), 0, -1.4), -s * 80.0, 0.9)
		_table_group(Vector3(s * (_hx + 2.0), 0, 1.4), "stool_red" if s < 0 else "stool_blue")
		_put("crates", Vector3(s * (_hx + 0.75), 0, _hz + 0.55), s * 20.0, 0.75)
		_put("plant_bush", Vector3(s * (_hx + 3.6), 0, _hz - 0.2))
		_lamp(Vector3(s * (_hx + 0.2), 2.1, -_hz + 0.4), 1.1, 6.0)
		_lamp(Vector3(s * (_hx + 1.4), 1.7, 1.6), 0.8, 4.5)
	_put("sign_chodem", Vector3(0, 2.3, -_hz - 0.9))
	_string(Vector3(-1.75, 1.95, -_hz - 0.9), Vector3(1.75, 1.95, -_hz - 0.9), ["bulb"], 0.4, 0.08)
	_put("scooter", Vector3(_hx + 3.9, 0, 0.6), -110.0)


func _lantern_street() -> void:
	var z: float = -_hz - 1.6
	var yellow := Color("#eeb44a")
	_wall(-_hx - 9.0, _hx + 9.0, z, 2.6, yellow, Color("#8a5436"))
	_roof(-_hx - 9.0, _hx + 9.0, z, 2.65, Color("#9c4a32"))
	for s: float in [-1.0, 1.0]:
		_put("window", Vector3(s * 2.55, 1.2, z + 0.08))
		_put("window", Vector3(s * (_hx + 1.9), 1.2, z + 0.08))
		_put("door", Vector3(s * 4.55, 0, z + 0.06), 0.0, 0.72)
		_put("sign_bunbo" if s < 0 else "sign_goicuon", Vector3(s * 4.55, 1.52, z + 0.22), 0.0, 0.78)
		_put("plant_flower", Vector3(s * 3.45, 0, z + 0.45))
		_put("plant_yellow", Vector3(s * (_hx + 0.55), 0, z + 0.5))
	_put("door", Vector3(0, 0, z + 0.06))
	_put("sign_hoian", Vector3(0, 2.1, z + 0.2), 0.0, 0.95)
	var colours: Array = ["lantern0", "lantern1", "lantern2", "lantern3", "lantern4", "lantern5"]
	_string(Vector3(-_hx - 1.2, 2.75, z + 0.6), Vector3(-1.3, 2.5, z + 0.6), colours, 0.72, 0.2, 0.85)
	_string(Vector3(1.3, 2.5, z + 0.6), Vector3(_hx + 1.2, 2.75, z + 0.6), colours, 0.72, 0.2, 0.85)
	for s: float in [-1.0, 1.0]:
		var px: float = s * (_hx + 1.1)
		_rod(Vector3(px, 0, z + 0.6), Vector3(px, 2.75, z + 0.6), 0.06, Color("#70432a"), 8)
		_rod(Vector3(px, 0, _hz + 0.3), Vector3(px, 1.75, _hz + 0.3), 0.05, Color("#70432a"), 8)
		_string(Vector3(px, 2.7, z + 0.6), Vector3(px, 1.75, _hz + 0.3), colours, 0.72, 0.3, 0.75)
		_table_group(Vector3(s * (_hx + 2.4), 0, -0.9 if s < 0 else 0.4), "stool_red" if s < 0 else "stool_blue")
		_put("plant_banana", Vector3(s * (_hx + 3.6), 0, 1.6 if s < 0 else -1.8), 0.0, 1.15)
		_put("bamboo", Vector3(s * (_hx + 2.6), 0, _hz - 0.3), 70.0 * s)
		_put("plant_flower", Vector3(s * (_hx + 0.55), 0, _hz + 0.55), 0.0, 0.85)
		_lamp(Vector3(s * (_hx - 0.5), 2.0, -_hz - 0.4), 1.0, 5.5)
		_lamp(Vector3(s * (_hx + 0.8), 1.6, 1.4), 0.7, 4.0, Color("#ff7a68"))
	_put("jars", Vector3(-1.7, 0, z + 0.45))
	_put("scooter_red", Vector3(_hx + 3.2, 0, 1.9), -35.0)
	# river edge on the near side
	var shore: float = _hz + 1.15
	_box(Vector3(0, -0.02, shore), Vector3(_hx * 2 + 28.0, 0.14, 0.3), Color("#c9a68a"))
	_quad(Rect2(-_hx - 14.0, shore + 0.15, _hx * 2 + 28.0, 7.0), -0.012, Color("#2d5a70"), WET)
	for i: int in 12:
		var p := Vector3(_rng.randf_range(-_hx - 3.0, _hx + 3.0), -0.005, shore + _rng.randf_range(0.5, 1.4))
		_disc(p, 0.13, 0.13, Color("#ffd27a"), GLOW, _solid)
		_disc(p + Vector3.UP * 0.012, 0.055, 0.055, Color(["#ff6a4a", "#ff9ab0", "#8fe0a0"][i % 3]), GLOW, _solid)


func _rain_level(level: LevelConfig) -> void:
	var z: float = -_hz - 1.55
	_wall(-_hx - 9.0, _hx + 9.0, z, 2.45, Color("#5d86a0"), Color("#35495f"))
	_roof(-_hx - 9.0, _hx + 9.0, z, 2.5, Color("#41597a"))
	_put("sign_quan", Vector3(0, 2.05, z + 0.22))
	for s: float in [-1.0, 1.0]:
		_put("window", Vector3(s * 2.45, 1.15, z + 0.08))
		_put("window", Vector3(s * (_hx + 1.5), 1.15, z + 0.08))
		_put("door", Vector3(s * 4.6, 0, z + 0.06))
		_put("awning_green", Vector3(s * 4.6, 2.15, z + 0.02), 0.0, 0.9)
		_put("awning_red", Vector3(s * 2.45, 1.98, z + 0.02), 0.0, 0.66)
		_put("sign_pho" if s < 0 else "sign_caphe", Vector3(s * (_hx - 0.6), 2.0, z + 0.2), 0.0, 0.75)
		_put("lantern0", Vector3(s * 1.55, 2.3, z + 0.38), 0.0, 0.85)
		_put("parasol_blue" if s < 0 else "parasol", Vector3(s * (_hx + 2.1), 0, -1.0), 20.0 * s)
		_table_group(Vector3(s * (_hx + 2.1), 0, -1.0), "stool_blue" if s < 0 else "stool_red")
		_put("plant_banana", Vector3(s * (_hx + 0.9), 0, -_hz - 0.6))
		_put("plant_bush", Vector3(s * (_hx + 0.65), 0, _hz + 0.4))
		_put("crates", Vector3(s * (_hx + 3.4), 0, 1.6), s * 35.0)
		_lamp(Vector3(s * (_hx * 0.5), 2.6, -_hz * 0.4), 1.0, 6.5)
		_lamp(Vector3(s * (_hx * 0.5), 2.4, _hz * 0.55), 0.7, 5.5)
		_put("pole", Vector3(s * (_hx + 1.5), 0, 0.9))
		_put("lantern0", Vector3(s * (_hx + 1.0), 2.1, 0.9), 0.0, 0.8)
		# warm light spilling onto the wet street
		_disc(Vector3(s * (_hx + 1.0), -0.008, 1.2), 0.7, 0.55, Color("#8a7a62"), WET)
	_put("scooter", Vector3(-_hx - 3.4, 0, 0.9), 70.0)
	_put("jars", Vector3(-_hx + 2.4, 0, z + 0.45))
	_put("bamboo", Vector3(_hx - 2.4, 0, z + 0.45))
	for i: int in 26:
		var side: float = -1.0 if i % 2 == 0 else 1.0
		var p := Vector3(side * (_hx + _rng.randf_range(0.6, 5.0)), -0.009, _rng.randf_range(-_hz - 1.0, _hz + 2.0))
		if i % 3 == 0:
			p = Vector3(_rng.randf_range(-_hx, _hx), -0.009, _hz + _rng.randf_range(0.5, 2.2))
		_disc(p, _rng.randf_range(0.25, 0.65), _rng.randf_range(0.18, 0.4), Color("#7f9fc4"), WET)
	_rain()
	_leak(level)


func _rain() -> void:
	var p := CPUParticles3D.new()
	p.name = "Rain"
	var drop := BoxMesh.new()
	drop.size = Vector3(0.012, 0.42, 0.012)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.78, 0.86, 1.0, 0.33)
	drop.material = m
	p.mesh = drop
	p.amount = 650
	p.lifetime = 0.55
	p.preprocess = 1.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(_hx + 9.0, 0.2, _hz + 5.0)
	p.position = Vector3(0, 6.2, 0)
	p.direction = Vector3(0.08, -1, 0)
	p.spread = 1.0
	p.gravity = Vector3.ZERO
	p.initial_velocity_min = 10.5
	p.initial_velocity_max = 11.5
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_root.add_child(p)


## Puddles and dripping water on every `~` tile, hidden until the leak starts.
func _leak(level: LevelConfig) -> void:
	var merger := MeshMerger.new()
	var drips := Node3D.new()
	var water := StandardMaterial3D.new()
	water.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	water.albedo_color = Color(0.36, 0.72, 0.98, 0.62)
	water.roughness = 0.04
	water.metallic_specular = 1.0
	water.emission_enabled = true
	water.emission = Color(0.1, 0.3, 0.5)
	var drop := SphereMesh.new()
	drop.radius = 0.03
	drop.height = 0.13
	drop.radial_segments = 6
	drop.rings = 3
	drop.material = water
	for row: int in level.size().y:
		for col: int in level.size().x:
			if level.layout[row][col] != "~":
				continue
			var at: Vector3 = level.tile_position(col, row)
			var puddle := MeshMerger.new()
			_disc(at + Vector3(0, 0.012, 0), 0.42, 0.4, Color.WHITE, WET, puddle)
			_disc(at + Vector3(0.22, 0.014, 0.2), 0.16, 0.13, Color.WHITE, WET, puddle)
			var built: Node3D = puddle.build("p")
			for mi: MeshInstance3D in ArtLib.meshes(built):
				mi.material_override = water
			merger.add(built)
			built.free()
			if (row + col) % 2 == 0:
				var p := CPUParticles3D.new()
				p.mesh = drop
				p.amount = 3
				p.lifetime = 0.6
				p.position = at + Vector3(0, 2.2, 0)
				p.gravity = Vector3(0, -12, 0)
				p.initial_velocity_min = 0.0
				p.initial_velocity_max = 0.1
				p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
				p.emission_sphere_radius = 0.25
				p.emitting = false
				p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				drips.add_child(p)
	var leak: Node3D = merger.build("Leak", false)
	leak.add_child(drips)
	leak.visible = false
	_root.leak_root = leak
	_root.add_child(leak)
