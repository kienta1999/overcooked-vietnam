class_name EnvironmentChanTinh extends RefCounted
## The boss level: the village feast ground at night, in front of an old shrine at the edge of the
## forest. The ogre sits between the shrine and the kitchen, so nothing stands in front of him.

## Half the width that stays clear for him around the seat.
const SEAT_CLEAR := 2.7
const WALL_BACK := 0.45

var _b: EnvironmentVisuals
var _hx: float
var _hz: float


func build(builder: EnvironmentVisuals, level: LevelConfig) -> void:
	_b = builder
	_hx = builder._hx
	_hz = builder._hz
	var seat: Vector3 = level.boss_seat()
	var rail: Vector2 = _b._lane.get("rail", Vector2.ZERO)
	_ground(seat, rail)
	_wall(rail)
	_shrine_and_trees(seat)
	_feast(seat, rail)
	_sides()
	_torches(seat)
	_lanterns(seat, rail)
	_mist()
	_lamps(seat)
	_b._leak(level)


func _boss(name: String, at: Vector3, yaw: float = 0.0, scale: float = 1.0) -> void:
	var prop: Node3D = ArtLib.model("boss/%s" % name, _b._lit)
	var basis := Basis(Vector3.UP, deg_to_rad(yaw)).scaled(Vector3.ONE * scale)
	_b._solid.add(prop, Transform3D(basis, at))
	prop.free()


func _put(name: String, at: Vector3, yaw: float = 0.0, scale: float = 1.0) -> void:
	_b._put(name, at, yaw, scale)


## A brick courtyard in front of the shrine, and the stone path the ogre came by.
func _ground(seat: Vector3, rail: Vector2) -> void:
	var z1: float = -_hz - 0.6
	for part: Vector2 in _b._split(seat.x - 4.6, seat.x + 4.6, rail):
		_b._tiles(part.x, part.y, -_hz - 6.0, z1, -0.012, Vector2(0.72, 0.36), ["#8a5f58", "#7d5450", "#946a5e"],
				Color("#43323a"), EnvironmentVisuals.MATTE, 0.035, true)
	for i: int in 90:
		var p := Vector3(_b._rng.randf_range(-_hx - 4.0, _hx + 4.0), -0.008,
				_b._rng.randf_range(-_hz - 6.0, _hz + 2.0))
		if absf(p.x) < _hx + 0.4 and absf(p.z) < _hz + 0.3:
			continue
		if rail != Vector2.ZERO and p.x > rail.x - 0.4 and p.x < rail.y + 0.4:
			continue
		_b._disc(p, _b._rng.randf_range(0.08, 0.3), _b._rng.randf_range(0.05, 0.2),
				Color(["#3e5a47", "#46634a", "#5a5566"][i % 3]), EnvironmentVisuals.MATTE)


## The old parapet he rests his hands on, open where the line passes.
func _wall(rail: Vector2) -> void:
	var z: float = -_hz - WALL_BACK
	for part: Vector2 in _b._split(-_hx - 4.0, _hx + 4.0, rail + Vector2(-0.35, 0.35) if rail != Vector2.ZERO else rail):
		var n: int = maxi(ceili((part.y - part.x) / 2.0), 1)
		var w: float = (part.y - part.x) / n
		for i: int in n:
			var prop: Node3D = ArtLib.model("boss/wall", _b._lit)
			_b._solid.add(prop, Transform3D(Basis.from_scale(Vector3(w / 2.0, 1, 1)),
					Vector3(part.x + w * (i + 0.5), 0, z)))
			prop.free()
		for x: float in [part.x, part.y]:
			if absf(x) < _hx + 1.0:
				_boss("wall_post", Vector3(x, 0, z))


func _shrine_and_trees(seat: Vector3) -> void:
	_boss("shrine", Vector3(seat.x, 0, seat.z - 2.25))
	_boss("banyan", Vector3(_hx + 3.9, 0, -_hz - 2.6), -8.0, 1.05)
	_boss("banyan", Vector3(-_hx - 2.4, 0, -_hz - 2.3), 20.0, 0.95)
	# the forest behind
	var x: float = -_hx - 8.0
	var i: int = 0
	while x < _hx + 9.0:
		var back: float = 6.0 + 0.9 * (i % 3)
		if absf(x - seat.x) > 3.4:
			_boss("tree%d" % (i % 2), Vector3(x, 0, -_hz - back + 1.4 * (i % 2)), _b._rng.randf() * 360.0,
					_b._rng.randf_range(0.85, 1.25))
		_boss("tree%d" % ((i + 1) % 2), Vector3(x + 0.6, 0, -_hz - back - 1.8), _b._rng.randf() * 360.0, 1.3)
		x += 1.25
		i += 1
	_boss("moon", Vector3(8.75, 2.1, -_hz - 2.35), 0.0, 0.85)
	for s: float in [-1.0, 1.0]:
		_put("jars", Vector3(seat.x + s * 3.55, 0, seat.z - 0.9), 0.0, 0.85)
		_put("bamboo", Vector3(seat.x + s * 3.9, 0, seat.z - 1.6), 0.0, 1.1)


## The feast laid out on the left: drum, offering table, stools and jars.
func _feast(seat: Vector3, rail: Vector2) -> void:
	var z: float = -_hz - 1.9
	_boss("feast_table", Vector3(-5.6, 0, z), 4.0, 1.05)
	_boss("drum", Vector3(-7.9, 0, z + 0.3), -18.0, 1.0)
	for k: int in 3:
		_put(["stool_red", "stool_blue", "stool_red"][k], Vector3(-6.4 + k * 0.8, 0, z + 0.75), 25.0 * k)
	_put("crates", Vector3(-3.95, 0, z - 0.2), 12.0, 0.8)
	# between the line and his left hand
	var mid: float = (rail.y + seat.x - SEAT_CLEAR) * 0.5 if rail != Vector2.ZERO else seat.x - SEAT_CLEAR - 0.8
	_put("jars", Vector3(mid, 0, z - 0.6), 0.0, 0.9)
	_put("plant_banana", Vector3(mid - 0.2, 0, z - 1.7), 0.0, 0.75)
	_put("plant_bush", Vector3(mid + 0.4, 0, z + 0.6), 0.0, 0.7)


## The two food carts, tables and greenery beside the kitchen.
func _sides() -> void:
	for s: float in [-1.0, 1.0]:
		_put("stall_red" if s < 0 else "stall_blue", Vector3(s * (_hx + 2.0), 0, -1.6), -s * 76.0, 0.95)
		_b._table_group(Vector3(s * (_hx + 1.75), 0, 1.3), "stool_red" if s < 0 else "stool_blue")
		_put("crates", Vector3(s * (_hx + 0.75), 0, _hz + 0.55), s * 20.0, 0.75)
		_put("plant_banana", Vector3(s * (_hx + 3.0), 0, 2.6), 0.0, 1.0)
		_put("plant_bush", Vector3(s * (_hx + 0.65), 0, -_hz - 1.2), 0.0, 0.8)
		_put("plant_flower", Vector3(s * (_hx - 1.2), 0, _hz + 0.75), 0.0, 0.8)
		_put("plant_bush", Vector3(s * (_hx - 4.5), 0, _hz + 0.8), 0.0, 0.7)
		_put("stool_red" if s < 0 else "stool_blue", Vector3(s * 3.2, 0, _hz + 0.95), s * 30.0)


func _torches(seat: Vector3) -> void:
	var mat: Array[Vector3] = [Vector3(seat.x - 3.25, 0, seat.z + 0.55), Vector3(seat.x + 3.25, 0, seat.z + 0.55),
			Vector3(-_hx - 0.55, 0, -_hz - 1.0), Vector3(-4.4, 0, -_hz - 0.95)]
	FireVisual.new().free()  # builds the shared flame
	for at: Vector3 in mat:
		_boss("torch", at)
		var flame := MeshInstance3D.new()
		flame.name = "TorchFlame"
		flame.mesh = FireVisual._flame_mesh
		flame.position = at + Vector3(0, 1.48, 0)
		flame.scale = Vector3.ONE * 0.55
		flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_b._root.add_child(flame)


func _lanterns(seat: Vector3, rail: Vector2) -> void:
	var colours: Array = ["lantern0", "lantern1", "lantern5"]
	var z: float = -_hz - 2.9
	var left: float = rail.x - 0.3 if rail != Vector2.ZERO else -2.0
	var right: float = rail.y + 0.3 if rail != Vector2.ZERO else -1.0
	for x: float in [-_hx - 0.9, left, right]:
		_b._rod(Vector3(x, 0, z), Vector3(x, 2.35, z), 0.055, Color("#7a5434"), 8)
	_b._string(Vector3(-_hx - 0.9, 2.3, z), Vector3(left, 2.3, z), colours, 0.8, 0.35, 0.75)
	_b._string(Vector3(right, 2.3, z), Vector3(seat.x - 3.2, 2.05, seat.z - 2.0), colours, 0.8, 0.3, 0.65)
	# along the eaves of the shrine
	_b._string(Vector3(seat.x - 3.1, 2.1, seat.z - 0.95), Vector3(seat.x + 3.1, 2.1, seat.z - 0.95),
			["lantern0", "lantern1"], 0.78, 0.12, 0.6)
	for s: float in [-1.0, 1.0]:
		var px: float = s * (_hx + 0.95)
		for pz: float in [-_hz + 0.2, _hz - 0.4]:
			_b._rod(Vector3(px, 0, pz), Vector3(px, 1.8, pz), 0.045, Color("#70432a"), 7)
		_b._string(Vector3(px, 1.8, -_hz + 0.2), Vector3(px, 1.8, _hz - 0.4), ["bulb"], 0.6, 0.25)


## Low pale banks of mist that drift along the edge of the forest.
func _mist() -> void:
	var fade := GradientTexture2D.new()
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 1.0])
	ramp.colors = PackedColorArray([Color(0.62, 0.7, 0.95, 0.2), Color(0.62, 0.7, 0.95, 0.0)])
	fade.gradient = ramp
	fade.fill = GradientTexture2D.FILL_RADIAL
	fade.fill_from = Vector2(0.5, 0.5)
	fade.fill_to = Vector2(1.0, 0.5)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = fade
	m.disable_fog = true
	for g: int in 2:
		var merger := MeshMerger.new()
		for k: int in 7:
			var plane := PlaneMesh.new()
			plane.size = Vector2(_b._rng.randf_range(2.6, 4.6), _b._rng.randf_range(0.9, 1.6))
			var at := Vector3(-_hx - 4.0 + (k + g * 0.5) * 3.6, 0.35 + 0.2 * g,
					-_hz - _b._rng.randf_range(2.6, 5.5))
			merger.add_arrays(plane.get_mesh_arrays(), Transform3D(Basis.IDENTITY, at), m)
		var node: Node3D = merger.build("Mist", false)
		_b._root.add_child(node)
		_b._root.add_floater(node, Vector3(0.6, 0.0, 0.0), 0.25 + 0.1 * g, g * 2.0)


func _lamps(seat: Vector3) -> void:
	_b._lamp(Vector3(-5.6, 2.0, -_hz - 1.2), 0.95, 5.5)
	_b._lamp(Vector3(seat.x - 3.0, 1.7, seat.z + 0.9), 0.8, 4.5)
	_b._lamp(Vector3(seat.x + 3.0, 1.7, seat.z + 0.9), 0.8, 4.5)
	_b._lamp(Vector3(-_hx - 0.6, 2.0, 1.2), 0.9, 5.0)
