class_name EnvironmentXuyenViet extends RefCounted
## Surroundings of the five Xuyên Việt levels, built with EnvironmentVisuals' helpers.
## The camera only sees about five units behind the kitchen and less height the farther back,
## so far landmarks are miniatures. Order tickets cover the top-left corner.

var _b: EnvironmentVisuals
var _hx: float
var _hz: float


func build(builder: EnvironmentVisuals, id: String) -> void:
	_b = builder
	_hx = builder._hx
	_hz = builder._hz
	match id:
		"ha_noi":
			_ha_noi()
		"hue":
			_hue()
		"da_nang":
			_da_nang()
		"hoi_an":
			_hoi_an()
		"sai_gon":
			_sai_gon()


## A point `back` units behind the kitchen.
func _back(x: float, back: float, y: float = 0.0) -> Vector3:
	return Vector3(x, y, -_hz - back)


func _put(name: String, at: Vector3, yaw: float = 0.0, scale: float = 1.0) -> void:
	_b._put(name, at, yaw, scale)


func _flat(x0: float, x1: float, z0: float, z1: float, y: float, color: String,
		kind: int = EnvironmentVisuals.MATTE) -> void:
	_b._quad(Rect2(x0, z0, x1 - x0, z1 - z0), y, Color(color), kind)


## A prop with its own width, height and depth scale.
func _squat(name: String, at: Vector3, scale: Vector3) -> void:
	var prop: Node3D = ArtLib.model("decor/%s" % name, _b._lit)
	_b._solid.add(prop, Transform3D(Basis.from_scale(scale), at))
	prop.free()


## Props merged into their own mesh so they can move together.
func _floating(entries: Array, amplitude: Vector3, speed: float, phase: float) -> void:
	var merger := MeshMerger.new()
	for e: Array in entries:
		var prop: Node3D = ArtLib.model("decor/%s" % e[0], _b._lit)
		var basis := Basis(Vector3.UP, deg_to_rad(float(e[2]))).scaled(Vector3.ONE * float(e[3]))
		merger.add(prop, Transform3D(basis, e[1] as Vector3))
		prop.free()
	var node: Node3D = merger.build("Floating", false)
	_b._root.add_child(node)
	_b._root.add_floater(node, amplitude, speed, phase)


## Two thin posts holding a sign board at height y.
func _sign_on_posts(name: String, at: Vector3, width: float, scale: float = 1.0) -> void:
	for s: float in [-1.0, 1.0]:
		var x: float = at.x + s * width * 0.4 * scale
		_b._rod(Vector3(x, 0, at.z - 0.08), Vector3(x, at.y, at.z - 0.08), 0.03, Color("#5a4032"), 7)
	_put(name, at, 0.0, scale)


# ---- Hà Nội: misty old quarter and the train street ------------------------

func _ha_noi() -> void:
	var track_x: float = _hx + 2.05
	# plain roofs farther back close the gaps between the house fronts
	var x: float = -_hx - 8.0
	var i: int = 0
	while x < _hx + 9.0:
		if absf(x - track_x) > 1.3:
			var h: float = 0.55 + 0.12 * ((i * 3) % 4)
			var wall: String = ["#b9b3a2", "#a7b3ac", "#bfae9c"][i % 3]
			_b._box(_back(x, 3.6, h * 0.5), Vector3(0.98, h, 0.5), Color(wall))
			for side: float in [-1.0, 1.0]:
				_b._box(_back(x, 3.6 - side * 0.2, h + 0.1), Vector3(1.04, 0.06, 0.46),
						Color(["#94645a", "#8a5e55", "#7f6a62"][i % 3]), EnvironmentVisuals.MATTE, 0.0, side * 0.45)
		x += 1.05
		i += 1
	x = -_hx - 6.6
	i = 0
	var widths: Array = [1.34, 1.14, 1.42, 1.2]
	while x < _hx + 7.0:
		var k: int = [0, 1, 2, 3, 1, 0, 3, 2][i % 8]
		var scale: float = [1.0, 0.95, 1.03, 0.97, 0.92][i % 5]
		var w: float = float(widths[k]) * scale
		if x + w > track_x - 0.8 and x < track_x + 0.8:
			x = track_x + 0.8
		_put("tube_house%d" % k, _back(x + w * 0.5, 1.85 + 0.17 * (i % 3)), 0.0, scale)
		x += w + 0.03
		i += 1
	_sign_on_posts("sign_cftrung", _back(-3.6, 1.1, 0.95), 1.9, 1.08)
	_put("sign_banhcuon", _back(0.15, 1.4, 1.05), 0.0, 1.12)
	_sign_on_posts("sign_buncha", _back(4.5, 1.1, 0.95), 1.5, 1.2)
	# pavement life in front of the houses
	_put("flower_bike", _back(-1.5, 0.95), 4.0, 1.05)
	_put("speaker_pole", _back(2.45, 1.25))
	_put("shoulder_pole", _back(2.95, 0.95), -8.0)
	_put("shoulder_pole", _back(-5.2, 1.05), 12.0)
	for px: float in [-5.7, 1.55, _hx - 0.8]:
		_put("plant_bush", _back(px, 1.55), 0.0, 0.7)
	for s: float in [-1.0, 1.0]:
		_put("stool_blue" if s < 0 else "stool_red", _back(1.3 * s + 0.6, 1.2), 20.0 * s, 0.9)
	# tangled wires from pole to pole
	var nodes: Array[Vector3] = [_back(-_hx - 1.4, 0.7, 2.55), _back(-3.9, 1.6, 2.15), _back(2.45, 1.25, 2.22),
			_back(track_x + 1.2, 1.3, 2.6)]
	_put("pole", _back(-_hx - 1.4, 0.7), 0.0, 0.8)
	_put("pole", _back(track_x + 1.2, 1.3), 0.0, 0.8)
	_b._rod(_back(-3.9, 1.6), _back(-3.9, 1.6, 2.15), 0.04, Color("#5b5a58"), 6)
	for n: int in nodes.size() - 1:
		for k: int in 5:
			var a: Vector3 = nodes[n] + Vector3(_b._rng.randf_range(-0.2, 0.2), _b._rng.randf_range(-0.3, 0.05), 0)
			var c: Vector3 = nodes[n + 1] + Vector3(_b._rng.randf_range(-0.2, 0.2), _b._rng.randf_range(-0.3, 0.05), 0)
			var mid: Vector3 = (a + c) * 0.5 + Vector3(0, -_b._rng.randf_range(0.08, 0.5), _b._rng.randf_range(-0.1, 0.1))
			_b._rod(a, mid, 0.008, Color("#26282e"), 3)
			_b._rod(mid, c, 0.008, Color("#26282e"), 3)
	# the train street on the right
	var z: float = -_hz - 5.0
	while z < _hz + 3.0:
		_put("rail_track", Vector3(track_x, 0.0, z))
		z += 2.0
	_put("loco", Vector3(track_x, 0.02, -_hz + 0.1), 0.0, 1.05)
	_smoke(Vector3(track_x + 0.26, 1.75, -_hz - 0.65))
	for pz: float in [0.6, 1.9]:
		_put("plant_yellow" if pz < 1.0 else "plant_flower", Vector3(_hx + 0.75, 0, pz), 0.0, 0.7)
	_put("stool_red", Vector3(track_x + 1.25, 0, 0.3), 15.0)
	_put("stool_blue", Vector3(track_x + 1.3, 0, 1.2), -10.0)
	# bún chả and coffee corner on the left
	_b._table_group(Vector3(-_hx - 1.65, 0, -0.45), "stool_blue")
	_b._table_group(Vector3(-_hx - 1.85, 0, 2.45), "stool_red")
	_put("shoulder_pole", Vector3(-_hx - 1.25, 0, 0.9), 62.0)
	_put("flower_bike", Vector3(-_hx - 1.2, 0, -2.4), 40.0, 0.9)
	_put("plant_banana", Vector3(-_hx - 3.0, 0, -2.0), 0.0, 0.9)
	for s: float in [-1.0, 1.0]:
		_put("plant_bush", Vector3(s * (_hx + 0.7), 0, _hz + 0.4), 0.0, 0.8)
		_put("plant_flower", Vector3(s * (_hx - 1.6), 0, _hz + 0.8), 0.0, 0.75)
	_b._lamp(_back(0.2, 0.9, 1.6), 0.55, 4.0)
	_b._lamp(_back(-4.6, 0.9, 1.6), 0.45, 3.5)
	_b._lamp(Vector3(-_hx - 1.2, 1.8, 0.2), 0.45, 3.5)
	_b._lamp(_back(track_x, -0.9, 1.0), 0.5, 3.0)


## Slow pale puffs above the locomotive.
func _smoke(at: Vector3) -> void:
	var p := CPUParticles3D.new()
	p.name = "Smoke"
	var puff := SphereMesh.new()
	puff.radius = 0.13
	puff.height = 0.26
	puff.radial_segments = 8
	puff.rings = 4
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	puff.material = m
	p.mesh = puff
	p.amount = 9
	p.lifetime = 2.8
	p.preprocess = 3.0
	p.direction = Vector3(0.25, 1, -0.3)
	p.spread = 8.0
	p.gravity = Vector3.ZERO
	p.initial_velocity_min = 0.25
	p.initial_velocity_max = 0.35
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.2
	var fade := Gradient.new()
	fade.set_color(0, Color(0.93, 0.94, 0.95, 0.6))
	fade.set_color(1, Color(0.93, 0.94, 0.95, 0.0))
	p.color_ramp = fade
	p.position = at
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_b._root.add_child(p)


# ---- Huế: the citadel gate over a lotus pond --------------------------------

func _hue() -> void:
	const BACK: float = 2.75
	# squashed so both roofs of the pavilion stay inside the frame
	_squat("citadel_gate", _back(0, BACK - 0.15), Vector3(0.92, 0.66, 0.8))
	for s: float in [-1.0, 1.0]:
		var x: float = 1.66 + 0.9
		while x < _hx + 7.0:
			_put("citadel_wall", _back(s * x, BACK + 0.1), 0.0, 0.9)
			x += 1.8
		# trees behind the wall
		for tx: float in [2.9, 5.7, 8.6]:
			_put("frangipani", _back(s * tx, 3.7 + 0.3 * (int(tx) % 2)), _b._rng.randf() * 360.0, 0.6)
		for bx: float in [2.15, 5.6, 8.4]:
			_put("banner_purple", _back(s * bx, BACK - 0.3), 0.0 if s > 0 else 180.0, 0.85)
	# lotus pond with a stone causeway to the middle gate
	var near: float = -_hz - 0.62
	var far: float = -_hz - BACK + 0.12
	for s: float in [-1.0, 1.0]:
		var x0: float = minf(s * 0.75, s * (_hx + 0.7))
		var x1: float = maxf(s * 0.75, s * (_hx + 0.7))
		_flat(x0, x1, far, near, -0.006, "#4f7f74", EnvironmentVisuals.WET)
		_flat(x0 + 0.25, x1 - 0.25, far + 0.3, near - 0.35, -0.004, "#457268", EnvironmentVisuals.WET)
		for edge: float in [s * 0.75, s * (_hx + 0.7)]:
			_b._box(Vector3(edge, 0.03, (near + far) * 0.5), Vector3(0.14, 0.12, near - far), Color("#c4b08c"))
		_b._box(Vector3((x0 + x1) * 0.5, 0.03, near), Vector3(x1 - x0, 0.12, 0.14), Color("#c4b08c"))
		var n: int = 0
		var lx: float = 1.3
		while lx < _hx + 0.2:
			var at: Vector3 = _back(s * lx, 1.15 + 0.85 * ((n * 2) % 3) * 0.6)
			_put("lotus%d" % [0, 1, 2, 1][n % 4], at, _b._rng.randf() * 360.0, _b._rng.randf_range(0.85, 1.1))
			if n % 2 == 0:
				_put("lotus2", _back(s * (lx + 0.45), 2.2 - 0.3 * (n % 3)), _b._rng.randf() * 360.0, 0.8)
			lx += 0.82
			n += 1
		for pz: float in [0.62, 1.55, 2.45]:
			_b._box(_back(s * 0.75, pz, 0.22), Vector3(0.12, 0.34, 0.12), Color("#d8c79e"))
			_b._box(_back(s * 0.75, pz, 0.42), Vector3(0.17, 0.07, 0.17), Color("#e2a93a"), EnvironmentVisuals.SATIN)
		# name boards standing in the pond
		_sign_on_posts("sign_nemlui" if s < 0 else "sign_bunbo_hue", _back(s * 3.9, 1.05, 0.82),
				1.8, 0.85)
		# sides: royal parasols, frangipani and hats
		_put("parasol_royal", Vector3(s * (_hx + 1.15), 0, -_hz - 0.45), 0.0, 1.1)
		_put("parasol_purple", Vector3(s * (_hx + 1.2), 0, 0.3), 0.0, 1.05)
		_put("parasol_royal", Vector3(s * (_hx + 1.15), 0, 2.4), 0.0, 0.95)
		_put("frangipani", Vector3(s * (_hx + 2.7), 0, -2.0 if s < 0 else -1.4), 90.0 * s, 0.95)
		_b._table_group(Vector3(s * (_hx + 2.0), 0, 1.45), "stool_red" if s < 0 else "stool_blue")
		_put("plant_yellow", Vector3(s * (_hx + 0.7), 0, _hz + 0.4), 0.0, 0.8)
		_put("lotus0", Vector3(s * (_hx - 1.3), 0, _hz + 1.0), 40.0 * s, 0.8)
		_put("plant_flower", Vector3(s * (_hx - 0.4), 0, _hz + 0.55), 0.0, 0.7)
	_put("hat_rack", Vector3(-_hx - 1.5, 0, -1.35), 24.0, 1.05)
	_put("hat_rack", Vector3(_hx + 2.5, 0, 0.55), -40.0, 0.9)
	_b._lamp(_back(-1.6, 1.6, 1.3), 0.7, 3.6)
	_b._lamp(_back(1.6, 1.6, 1.3), 0.7, 3.6)
	_b._lamp(Vector3(-_hx - 1.2, 1.6, -0.6), 0.55, 4.0)
	_b._lamp(Vector3(_hx + 1.2, 1.6, -0.6), 0.55, 4.0)


# ---- Đà Nẵng: the beach and the Dragon Bridge ------------------------------

func _da_nang() -> void:
	const SHORE: float = 2.05
	# wipe the paving joints with plain sand, then ripple it
	_flat(-_hx - 14.0, _hx + 14.0, -_hz - 11.0, _hz + 8.0, -0.016, "#cfb684")
	for s: float in [-1.0, 1.0]:
		_b._box(Vector3(s * (_hx + 0.09), 0.0, 0), Vector3(0.18, 0.085, _hz * 2 + 0.34), Color("#b98a55"))
	for i: int in 120:
		var p := Vector3(_b._rng.randf_range(-_hx - 5.0, _hx + 5.0), -0.014,
				_b._rng.randf_range(-_hz - 1.7, _hz + 2.0))
		if absf(p.x) < _hx + 0.3 and absf(p.z) < _hz + 0.2:
			continue
		var c: String = ["#c4a772", "#dbc595", "#bea06c"][i % 3]
		_b._disc(p, _b._rng.randf_range(0.12, 0.45), _b._rng.randf_range(0.05, 0.13), Color(c),
				EnvironmentVisuals.MATTE)
	# wet sand, then three tones of sea
	_flat(-_hx - 14.0, _hx + 14.0, -_hz - SHORE, -_hz - SHORE + 0.34, -0.012, "#b59c74", EnvironmentVisuals.WET)
	_flat(-_hx - 14.0, _hx + 14.0, -_hz - 2.75, -_hz - SHORE, -0.010, "#6fc4bc", EnvironmentVisuals.WET)
	_flat(-_hx - 14.0, _hx + 14.0, -_hz - 3.9, -_hz - 2.75, -0.009, "#3fa8b6", EnvironmentVisuals.WET)
	_flat(-_hx - 14.0, _hx + 14.0, -_hz - 11.0, -_hz - 3.9, -0.008, "#2f8aa8", EnvironmentVisuals.WET)
	_foam(SHORE, 0.085, "#f4fbf8", Vector3(0, 0, 0.11), 1.1, 0.0)
	_foam(SHORE + 0.55, 0.045, "#d4f0ea", Vector3(0, 0, 0.14), 1.1, 1.6)
	_foam(3.2, 0.03, "#a8dcdc", Vector3(0.2, 0, 0.05), 0.7, 3.0)
	_foam(4.4, 0.025, "#8cc8d4", Vector3(-0.2, 0, 0.04), 0.6, 1.0)
	_put("dragon_bridge", _back(0.5, 3.25, -0.04), 0.0, 0.9)
	_sign_on_posts("sign_miquang", _back(4.4, 0.98, 1.0), 1.7, 0.95)
	_put("beach_shack", _back(4.5, 1.45), -6.0, 0.9)
	_sign_on_posts("sign_chesau", _back(-4.3, 0.98, 1.0), 2.0, 0.9)
	_put("beach_shack", _back(-4.3, 1.45), 6.0, 0.9)
	_put("basket_boat", _back(-2.25, 1.55, -0.02), 25.0, 0.82)
	_put("basket_boat", _back(-1.15, 1.05, -0.02), -50.0, 0.7)
	_floating([["basket_boat", _back(2.1, 2.55, -0.1), 70.0, 0.65]], Vector3(0, 0.035, 0), 1.3, 0.5)
	_put("parasol", _back(2.15, 1.0), 0.0, 0.56)
	_put("beach_chair", _back(1.45, 0.95), 12.0, 0.85)
	_put("beach_chair", _back(2.8, 0.95), -12.0, 0.85)
	_put("starfish", _back(0.4, 0.9), 20.0)
	_put("palm0", _back(-_hx - 0.6, 1.35), 180.0, 1.0)
	_put("palm0", _back(_hx + 0.8, 1.2), 0.0, 1.05)
	for s: float in [-1.0, 1.0]:
		_put("palm1", Vector3(s * (_hx + 2.2), 0, -1.7), 90.0 + 90.0 * s, 1.05)
		var shade: String = "parasol_blue" if s < 0 else "parasol"
		_put(shade, Vector3(s * (_hx + 1.75), 0, 0.55), 20.0 * s, 0.85)
		_put("beach_chair", Vector3(s * (_hx + 1.05), 0, 0.75), -20.0 * s)
		_put("beach_chair", Vector3(s * (_hx + 2.4), 0, 1.0), -35.0 * s)
		_put("basket_boat", Vector3(s * (_hx + 1.35), 0.0, 2.5 if s < 0 else -0.55), 40.0 * s, 0.85)
		_put("starfish", Vector3(s * (_hx + 0.7), 0, 1.65), 50.0 * s, 0.9)
		_put("starfish", Vector3(s * (_hx - 1.9), 0, _hz + 0.75), 10.0 * s, 0.85)
		_put("plant_banana", Vector3(s * (_hx + 3.4), 0, 2.0), 0.0, 0.9)
	_b._table_group(Vector3(_hx + 1.7, 0, 2.6), "stool_blue")
	_b._lamp(_back(-4.3, 0.6, 1.4), 0.35, 3.0)
	_b._lamp(_back(4.5, 0.6, 1.4), 0.35, 3.0)


## A wavy line of surf across the whole beach.
func _foam(back: float, width: float, color: String, drift: Vector3, speed: float, phase: float) -> void:
	var merger := MeshMerger.new()
	var x: float = -_hx - 9.0
	var prev := Vector3.ZERO
	var first := true
	while x < _hx + 9.0:
		var z: float = -_hz - back + 0.09 * sin(x * 1.9 + phase) + 0.05 * sin(x * 4.3 + phase * 2.0)
		var p := Vector3(x, -0.002, z)
		if not first:
			var side := Vector3(0, 0, width * (0.7 + 0.5 * absf(sin(x * 2.7 + phase))))
			var arrays: Array = []
			arrays.resize(Mesh.ARRAY_MAX)
			arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([prev - side, p - side, p + side, prev + side])
			arrays[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP])
			arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
			_b._raw(merger, arrays, Transform3D.IDENTITY, Color(color), EnvironmentVisuals.SATIN, ArtLib.material())
		prev = p
		first = false
		x += 0.3
	var node: Node3D = merger.build("Foam", false)
	_b._root.add_child(node)
	_b._root.add_floater(node, drift, speed, phase)


# ---- Hội An: the river at dusk and the covered bridge ----------------------

func _hoi_an() -> void:
	const QUAY: float = 0.95
	const BANK: float = 3.7
	_flat(-_hx - 14.0, _hx + 14.0, -_hz - BANK, -_hz - QUAY, -0.012, "#2b5266", EnvironmentVisuals.WET)
	_b._box(_back(0, QUAY, 0.0), Vector3(_hx * 2 + 26.0, 0.14, 0.2), Color("#a08474"))
	_b._box(_back(0, BANK, 0.04), Vector3(_hx * 2 + 26.0, 0.2, 0.2), Color("#8a7268"))
	# sunset streaks on the water
	for i: int in 34:
		var p: Vector3 = _back(_b._rng.randf_range(-_hx - 2.0, _hx + 2.0), _b._rng.randf_range(1.25, 3.4), -0.008)
		var c: String = ["#d9885a", "#b86a70", "#57849a", "#f0b060"][i % 4]
		_b._disc(p, _b._rng.randf_range(0.2, 0.55), 0.022, Color(c), EnvironmentVisuals.WET)
	# old town on the far bank
	var x: float = -_hx - 7.0
	var i: int = 0
	while x < _hx + 7.5:
		_put("old_house%d" % [0, 1, 2, 0, 2, 1][i % 6], _back(x, BANK + 0.35), 0.0, 0.74)
		if i % 4 == 1:
			_put("bamboo", _back(x + 0.6, BANK + 0.15), 0.0, 0.55)
		x += 1.22
		i += 1
	for k: int in 9:
		_put("lantern%d" % [5, 1, 0][k % 3], _back(-5.9 + k * 1.3, BANK - 0.05, 0.75), 0.0, 0.5)
	# Chùa Cầu with its stone landings
	const BRIDGE_X: float = 2.3
	_put("covered_bridge", _back(BRIDGE_X, 2.2), 0.0, 0.97)
	for s: float in [-1.0, 1.0]:
		var ex: float = BRIDGE_X + s * 2.55
		_b._box(_back(ex, 2.75, 0.11), Vector3(0.7, 0.26, 1.9), Color("#8d7c72"))
		_put("lantern0", _back(ex, 2.3, 1.2), 0.0, 0.6)
		_b._rod(_back(ex, 2.3, 0.2), _back(ex, 2.3, 1.2), 0.03, Color("#4a3228"), 7)
	_floating([["sampan0", _back(-1.75, 2.1, -0.06), 6.0, 0.95]], Vector3(0, 0.03, 0), 1.2, 0.0)
	_floating([["sampan1", _back(-4.2, 2.95, -0.06), -12.0, 0.8]], Vector3(0, 0.03, 0), 1.05, 2.0)
	_floating([["sampan1", _back(6.4, 1.55, -0.06), 14.0, 0.8]], Vector3(0, 0.028, 0), 1.3, 4.0)
	# floating flower lanterns, in three groups that bob out of step
	var spots: Array = [Vector2(-3.7, 1.45), Vector2(-3.0, 1.95), Vector2(-0.45, 1.5), Vector2(0.4, 1.75),
			Vector2(-0.1, 3.0), Vector2(-2.7, 3.1), Vector2(1.3, 1.45), Vector2(2.6, 1.7), Vector2(3.5, 1.35),
			Vector2(-4.8, 1.8), Vector2(4.9, 1.55), Vector2(-1.1, 2.75), Vector2(-5.6, 2.55), Vector2(0.9, 2.95),
			Vector2(5.5, 3.1), Vector2(-3.55, 2.45), Vector2(4.2, 1.85), Vector2(-2.35, 1.35)]
	for g: int in 3:
		var entries: Array = []
		for k: int in range(g, spots.size(), 3):
			var at: Vector2 = spots[k]
			entries.append(["flower_lantern%d" % ((k / 2 + g) % 3), _back(at.x, at.y, 0.0), k * 37.0, 0.9])
		_floating(entries, Vector3(0.04, 0.015, 0.0), 0.9 + 0.2 * g, g * 2.1)
	# ochre walls framing the river, with the dish names
	for s: float in [-1.0, 1.0]:
		_put("yellow_wall", _back(s * (_hx + 0.3), 1.2), 0.0, 0.95)
		_put("yellow_wall", _back(s * (_hx + 2.55), 1.0), 0.0, 1.0)
		_put("sign_comga" if s < 0 else "sign_banhxeo", _back(s * (_hx - 0.3), 0.92, 1.0), 0.0, 0.85)
		_put("bougainvillea", _back(s * (_hx + 1.35), 0.9), 0.0 if s < 0 else 180.0, 1.05)
		_put("lantern%d" % (0 if s < 0 else 5), _back(s * (_hx + 0.8), 0.78, 1.38), 0.0, 0.72)
		# houses along both sides of the lane, fronts turned to the kitchen
		_put("old_house1", Vector3(s * (_hx + 2.15), 0, -2.0), -68.0 * s, 1.0)
		_put("old_house0", Vector3(s * (_hx + 2.2), 0, -0.3), -72.0 * s, 1.0)
		_put("old_house2", Vector3(s * (_hx + 2.35), 0, 1.6), -76.0 * s, 0.95)
		_put("bougainvillea", Vector3(s * (_hx + 1.35), 0, -1.15), -90.0 * s, 0.85)
		_put("plant_yellow", Vector3(s * (_hx + 0.75), 0, _hz + 0.4), 0.0, 0.8)
		if s < 0:
			_put("shoulder_pole", Vector3(s * (_hx + 1.3), 0, 2.6), -80.0 * s)
		else:
			_b._table_group(Vector3(_hx + 1.7, 0, 2.7), "stool_red")
		_put("lantern0", Vector3(s * (_hx + 1.4), 1.0, -0.3), 0.0, 0.7)
		_put("plant_bush", Vector3(s * (_hx - 1.5), 0, _hz + 0.85), 0.0, 0.7)
		_b._lamp(Vector3(s * (_hx + 0.9), 1.5, -0.6), 0.85, 4.0)
	_b._lamp(_back(BRIDGE_X, 1.6, 1.0), 0.9, 3.5)
	_b._lamp(_back(-2.2, 1.9, 0.7), 0.6, 3.5, Color("#ff8a5a"))


# ---- Sài Gòn: neon night around Bến Thành ----------------------------------

func _sai_gon() -> void:
	# the roundabout road in front of the market
	_flat(-_hx - 14.0, _hx + 14.0, -_hz - 1.55, -_hz - 0.55, -0.012, "#282b42", EnvironmentVisuals.WET)
	var x: float = -_hx - 9.0
	while x < _hx + 9.0:
		_flat(x, x + 0.55, -_hz - 1.09, -_hz - 1.01, -0.008, "#b9a860")
		x += 1.2
	for k: int in 7:
		_flat(-0.9 + k * 0.28, -0.74 + k * 0.28, -_hz - 1.5, -_hz - 0.6, -0.006, "#a8a8bc")
	_put("benthanh_gate", _back(0, 2.2), 0.0, 0.86)
	# the alley on the left
	var i: int = 0
	x = -2.9
	var widths: Array = [1.5, 1.3, 1.6, 1.2]
	while x > -_hx - 7.0:
		var k: int = [2, 0, 1, 3][i % 4]
		var w: float = float(widths[k]) * 0.82
		_put("alley_house%d" % k, _back(x - w * 0.5, 2.15 + 0.2 * (i % 2)), 0.0, 0.82)
		x -= w + 0.05
		i += 1
	# the skyline on the right
	_put("city_block0", _back(2.85, 2.75), 0.0, 1.0)
	_put("tower_helipad", _back(3.7, 1.95), 0.0, 0.92)
	_put("city_block1", _back(4.45, 2.6), 0.0, 1.0)
	_put("tower_bundle", _back(5.25, 1.9), 0.0, 0.9)
	_put("city_block2", _back(6.15, 2.4), 0.0, 1.0)
	_put("city_block1", _back(3.0, 4.0), 0.0, 0.8)
	_put("city_block2", _back(6.8, 3.6), 0.0, 0.8)
	x = 6.9
	i = 0
	while x < _hx + 7.0:
		var k: int = [1, 3, 0, 2][i % 4]
		var w: float = float(widths[k]) * 0.82
		_put("alley_house%d" % k, _back(x + w * 0.5, 2.1 + 0.2 * (i % 2)), 0.0, 0.82)
		x += w + 0.05
		i += 1
	x = -_hx - 6.0
	i = 0
	while x < _hx + 7.0:
		_put("city_block%d" % (i % 3), _back(x, 4.1), 0.0, 0.7)
		x += 1.25
		i += 1
	_put("neon_comtam", _back(-4.2, 1.55, 0.95), 0.0, 1.25)
	_put("neon_hutieu", _back(4.45, 1.3, 0.78), 0.0, 1.15)
	var blades: Array = [["blade_bun", -6.25], ["blade_oc", -2.95], ["blade_pho", 6.9], ["blade_che", 8.55]]
	for blade: Array in blades:
		_put(blade[0], _back(float(blade[1]), 1.45, 0.3), 0.0, 1.15)
	_put("scooter", _back(-5.6, 1.25), 12.0, 0.66)
	_put("scooter_red", _back(2.6, 1.0), 172.0, 0.66)
	_put("plant_banana", _back(-2.3, 1.7), 0.0, 0.62)
	_put("plant_banana", _back(2.3, 2.1), 0.0, 0.7)
	for s: float in [-1.0, 1.0]:
		# parked scooters along the kerb
		for k: int in 2:
			_put("scooter_red" if (k + int(s)) % 2 == 0 else "scooter",
					Vector3(s * (_hx + 1.15), 0, -2.0 + k * 1.05), 8.0 * s + (0.0 if s < 0 else 180.0), 0.9)
		_put("plant_bush", Vector3(s * (_hx + 0.6), 0, 1.75), 0.0, 0.7)
		_put("plant_flower", Vector3(s * (_hx + 0.7), 0, _hz + 0.4), 0.0, 0.8)
		_put("plant_banana", Vector3(s * (_hx + 3.1), 0, -2.0), 0.0, 0.9)
		_b._table_group(Vector3(s * (_hx + 2.0), 0, 2.45), "stool_red" if s < 0 else "stool_blue")
		_b._box(Vector3(s * (_hx + 2.35), 0.0, -0.3), Vector3(0.1, 0.05, 5.4), Color("#77799a"))
	_put("neon_caphe", Vector3(-_hx - 1.05, 0, 0.85), 8.0, 0.74)
	_put("neon_saigon", Vector3(_hx + 1.05, 0, 0.85), -8.0, 0.88)
	_put("crates", Vector3(-_hx - 1.3, 0, 1.75), 25.0, 0.7)
	_b._lamp(_back(0, 0.7, 1.7), 0.95, 4.2)
	_b._lamp(_back(-4.4, 0.6, 1.3), 1.1, 4.5, Color("#ff5aa8"))
	_b._lamp(_back(4.6, 0.6, 1.3), 1.1, 4.5, Color("#4ad8ff"))
	_b._lamp(Vector3(-_hx - 1.3, 1.5, 1.2), 0.7, 4.0, Color("#ff8a5a"))
