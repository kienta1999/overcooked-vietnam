class_name HazardVisuals extends Node3D
## Moving obstacles: their models, the lane or river under them and the warning signs.
## An instance is the sign set of one level; EnvironmentArt.set_hazard() drives it.
##
## Directions: +1 travels toward +X (street) or +Z (rails), -1 the other way.

const SCOOTER_VARIANTS: int = 4
const BOAT_TOP: float = 0.3

var _overlay: ShaderMaterial
var _overlay_node: MeshInstance3D
var _entry: Node3D
var _lamps: Array[MeshInstance3D] = []
var _arms: Array[Node3D] = []
var _state: StringName = &"idle"
var _direction: int = 1
var _time: float = 0.0
var _rail: bool = false
var _half_length: float = 0.0
var _centre: float = 0.0

static var _lamp_off: StandardMaterial3D


## &"train", &"scooter" (variant 0..3) or &"boat". Origin on the floor in the middle, front +Z.
static func make(kind: StringName, variant: int = 0) -> Node3D:
	var out := Node3D.new()
	out.name = String(kind)
	match kind:
		&"train":
			out.add_child(ArtLib.model("hazards/train"))
		&"scooter":
			out.add_child(ArtLib.model("hazards/scooter%d" % posmod(variant, SCOOTER_VARIANTS)))
			# the headlight stays readable during a blackout
			var beam: MeshInstance3D = _beam(1.7, 0.12, 0.52, Color(1.0, 0.86, 0.45, 0.75))
			beam.position = Vector3(0, 0.09, 0.8)
			out.add_child(beam)
			var light := OmniLight3D.new()
			light.position = Vector3(0, 0.8, 1.35)
			light.light_color = Color("#ffdf8a")
			light.light_energy = 1.3
			light.omni_range = 2.4
			out.add_child(light)
		&"boat":
			out.add_child(ArtLib.model("hazards/boat"))
			var top := Marker3D.new()
			top.name = "Top"
			top.position = Vector3(0, BOAT_TOP, 0)
			out.add_child(top)
		_:
			push_warning("unknown hazard %s" % kind)
	return out


## What the layout asks for: any of "rail" (Vector2 x0,x1), "street" (Vector2 z0,z1),
## "river" (Vector2 x0,x1) with "bridges" (row numbers).
static func lanes(level: LevelConfig) -> Dictionary:
	var size: Vector2i = level.size()
	var out: Dictionary = {}
	var rail: Array[int] = []
	var water: Array[int] = []
	var street: Array[int] = []
	for col: int in size.x:
		var full: bool = true
		var wet: bool = false
		for row: int in size.y:
			var c: String = level.layout[row][col]
			full = full and c == "="
			wet = wet or c == "-"
		if full:
			rail.append(col)
		if wet:
			water.append(col)
	for row: int in size.y:
		if level.layout[row].count("=") == size.x:
			street.append(row)
	var x0: float = -size.x / 2.0
	var z0: float = -size.y / 2.0
	if not rail.is_empty():
		out["rail"] = Vector2(x0 + rail[0], x0 + rail[-1] + 1)
	if not street.is_empty():
		out["street"] = Vector2(z0 + street[0], z0 + street[-1] + 1)
	if not water.is_empty():
		out["river"] = Vector2(x0 + water[0], x0 + water[-1] + 1)
		var bridges: Array[int] = []
		for row: int in size.y:
			if level.layout[row][water[0]] != "-":
				bridges.append(row)
		out["bridges"] = bridges
	return out


## A sheet of river water (shared material, flows as described in river.gdshader).
static func water(x0: float, x1: float, z0: float, z1: float, y: float, material: ShaderMaterial) -> MeshInstance3D:
	var plane := PlaneMesh.new()
	plane.size = Vector2(x1 - x0, z1 - z0)
	var mi := MeshInstance3D.new()
	mi.mesh = plane
	mi.material_override = material
	mi.position = Vector3((x0 + x1) * 0.5, y, (z0 + z1) * 0.5)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


static func water_material(half_width: float, mouth_z: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://assets/shaders/river.gdshader") as Shader
	m.set_shader_parameter(&"half_width", half_width)
	m.set_shader_parameter(&"mouth_z", mouth_z)
	return m


## Draws the lanes into the environment and returns the sign set, or null without a lane.
static func ground(b: EnvironmentVisuals, level: LevelConfig, lane: Dictionary) -> HazardVisuals:
	if lane.has("rail"):
		return _rails(b, lane.rail as Vector2)
	if lane.has("street"):
		return _street(b, lane.street as Vector2)
	if lane.has("river"):
		_river(b, level, lane)
	return null


static func _rails(b: EnvironmentVisuals, x: Vector2) -> HazardVisuals:
	var hz: float = b._hz
	var mid: float = (x.x + x.y) * 0.5
	var z0: float = -hz - 11.0
	var z1: float = hz + 6.0
	b._quad(Rect2(x.x, z0, x.y - x.x, z1 - z0), -0.006, Color("#57504a"), EnvironmentVisuals.MATTE)
	var z: float = z0 + 0.16
	var i: int = 0
	while z < z1:
		b._box(Vector3(mid, 0.0, z), Vector3(1.66, 0.04, 0.15), Color("#6e4a33" if i % 3 else "#5e3f2c"))
		for k: int in 2:
			var at := Vector3(mid + b._rng.randf_range(-0.9, 0.9), 0.0, z + 0.17)
			b._box(at, Vector3(0.07, 0.025, 0.06), Color("#948b80"), EnvironmentVisuals.MATTE, b._rng.randf() * PI)
		z += 0.34
		i += 1
	for s: float in [-1.0, 1.0]:
		b._box(Vector3(mid + s * 0.6, 0.042, (z0 + z1) * 0.5), Vector3(0.09, 0.05, z1 - z0), Color("#d3dae0"),
				EnvironmentVisuals.METAL)
		# yellow and black kerb: step over it and you are on the track
		z = -hz
		i = 0
		while z < hz - 0.01:
			b._box(Vector3(mid + s * ((x.y - x.x) * 0.5 - 0.06), 0.006, z + 0.125), Vector3(0.12, 0.022, 0.25),
					Color("#ffc61a" if i % 2 == 0 else "#2a2a30"), EnvironmentVisuals.SATIN)
			z += 0.25
			i += 1
	var signs := HazardVisuals.new()
	signs._setup(true, mid, (x.y - x.x) * 0.5, hz)
	for s: float in [-1.0, 1.0]:
		var side: float = (x.y - x.x) * 0.5 + 0.3
		signs._add_signal(Vector3(mid + s * side, 0, -hz - 0.45), 1.0)
		signs._add_signal(Vector3(mid + s * (side - 0.08), 0, hz + 0.24), 0.5)
		var bar: Node3D = ArtLib.model("hazards/barrier")
		# swings down across the pavement, never across the rails
		bar.position = Vector3(mid + s * side, 0, -hz - 0.9)
		bar.rotation.y = -s * PI / 2
		signs.add_child(bar)
		var arm: Node3D = ArtLib.find(bar, "Arm")
		arm.rotation.x = 1.35
		signs._arms.append(arm)
	return signs


static func _street(b: EnvironmentVisuals, z: Vector2) -> HazardVisuals:
	var hx: float = b._hx
	var width: float = z.y - z.x
	var mid: float = (z.x + z.y) * 0.5
	var x0: float = -hx - 14.0
	var x1: float = hx + 14.0
	b._quad(Rect2(x0, z.x, x1 - x0, width), 0.001, Color("#2e303c"), EnvironmentVisuals.SATIN)
	# worn paint: yellow edges and a broken white middle line, chipped here and there
	for edge: float in [z.x + 0.07, z.y - 0.07]:
		var x: float = x0
		while x < x1:
			var run: float = b._rng.randf_range(0.5, 1.3)
			var tone: Color = Color("#ffc61a").darkened(b._rng.randf() * 0.18)
			b._quad(Rect2(x, edge - 0.045, run, 0.09), 0.005, tone, EnvironmentVisuals.SATIN)
			x += run + b._rng.randf_range(0.015, 0.09)
	var dx: float = x0
	while dx < x1:
		b._quad(Rect2(dx, mid - 0.035, 0.45, 0.07), 0.005, Color("#c3c2c8").darkened(b._rng.randf() * 0.3),
				EnvironmentVisuals.MATTE)
		dx += 0.95
	for i: int in 46:
		var at := Vector3(b._rng.randf_range(-hx - 3.0, hx + 3.0), 0.003, mid + b._rng.randf_range(-0.3, 0.3))
		b._quad(Rect2(at.x, at.z, b._rng.randf_range(0.15, 0.7), 0.035), 0.003, Color("#20212a"),
				EnvironmentVisuals.WET)
	var signs := HazardVisuals.new()
	signs._setup(false, mid, width * 0.5, hx)
	return signs


static func _river(b: EnvironmentVisuals, level: LevelConfig, lane: Dictionary) -> void:
	var hz: float = b._hz
	var x: Vector2 = lane.river
	var mid: float = (x.x + x.y) * 0.5
	var half: float = (x.y - x.x) * 0.5
	var top: float = -hz - 1.1
	var mat: ShaderMaterial = water_material(half, -hz - 1.9)
	b._root.add_child(water(x.x, x.y, top, hz + 8.0, -0.004, mat))
	var bridge_z: Array[float] = []
	for row: int in lane.bridges as Array[int]:
		bridge_z.append(level.tile_position(0, row).z)
	for s: float in [-1.0, 1.0]:
		var z: float = top + 0.15
		var i: int = 0
		while z < hz + 6.0:
			var stone := Color(["#cdb9a2", "#b9a48e", "#d8c6ac"][i % 3])
			b._box(Vector3(mid + s * (half - 0.065), 0.025, z + 0.2), Vector3(0.14, 0.09, 0.39), stone)
			z += 0.41
			i += 1
	for bz: float in bridge_z:
		var bridge: Node3D = ArtLib.model("hazards/bridge")
		b._solid.add(bridge, Transform3D(Basis.from_scale(Vector3((x.y - x.x) / 3.0, 1, 1)), Vector3(mid, 0, bz)))
		bridge.free()
	var rows: Array = _boat_rows(level)
	for row: int in rows:
		var bz: float = level.tile_position(0, row).z
		for s: float in [-1.0, 1.0]:
			var bank: float = mid + s * (half + 0.07)
			for e: float in [-0.43, 0.43]:
				var post: Node3D = ArtLib.model("hazards/mooring")
				b._solid.add(post, Transform3D(Basis.IDENTITY, Vector3(bank, 0, bz + e)))
				post.free()
			# painted frame on the floor tile to stand on while using the docked boat
			var cx: float = mid + s * (half + 0.55)
			for e: float in [-0.38, 0.38]:
				for k: float in [-0.3, 0.3]:
					b._quad(Rect2(cx + k - 0.1, bz + e - 0.035, 0.2, 0.07), 0.006, Color("#ffc61a"),
							EnvironmentVisuals.SATIN)
					b._quad(Rect2(cx + k * 1.27 - 0.035, bz + e * 0.82 - 0.1, 0.07, 0.2), 0.006, Color("#ffc61a"),
							EnvironmentVisuals.SATIN)
		# guide ropes: this is where the boat goes
		for e: float in [-0.43, 0.43]:
			b._rod(Vector3(x.x - 0.05, 0.12, bz + e), Vector3(x.y + 0.05, 0.12, bz + e), 0.016, Color("#f0ddab"))


static func _boat_rows(level: LevelConfig) -> Array:
	var hazard: Variant = level.get("hazard")
	if hazard is Dictionary and (hazard as Dictionary).has("rows"):
		return ((hazard as Dictionary).rows as Array).map(func(v: Variant) -> int: return int(v))
	return [2, 4]


## Ground glow spreading toward +Z from the origin.
static func _beam(length: float, near: float, far: float, color: Color) -> MeshInstance3D:
	var verts := PackedVector3Array()
	var colors := PackedColorArray()
	var idx := PackedInt32Array()
	var clear := Color(color, 0.0)
	var rows: int = 4
	for r: int in rows + 1:
		var t: float = float(r) / rows
		var w: float = lerpf(near, far, t)
		var core := Color(color, color.a * (1.0 - t) * (1.0 - t * 0.4))
		for k: int in 3:
			verts.append(Vector3((k - 1) * w, 0.0, length * t))
			colors.append(core if k == 1 else clear)
	for r: int in rows:
		for k: int in 2:
			var a: int = r * 3 + k
			idx.append_array([a, a + 1, a + 4, a, a + 4, a + 3])
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.vertex_color_use_as_albedo = true
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


func _setup(rail: bool, centre: float, half_width: float, half_length: float) -> void:
	name = "HazardSigns"
	_rail = rail
	_centre = centre
	_half_length = half_length
	_overlay = ShaderMaterial.new()
	_overlay.shader = load("res://assets/shaders/hazard_lane.gdshader") as Shader
	_overlay.set_shader_parameter(&"along_x", 0.0 if rail else 1.0)
	_overlay.set_shader_parameter(&"centre", centre)
	_overlay.set_shader_parameter(&"half_width", half_width)
	var plane := PlaneMesh.new()
	var long: float = half_length * 2.0 + (1.6 if rail else 5.0)
	plane.size = Vector2(half_width * 2.0, long) if rail else Vector2(long, half_width * 2.0)
	_overlay_node = MeshInstance3D.new()
	_overlay_node.mesh = plane
	_overlay_node.material_override = _overlay
	_overlay_node.position = Vector3(centre, 0.08, 0.0) if rail else Vector3(0.0, 0.03, centre)
	_overlay_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_overlay_node.visible = false
	add_child(_overlay_node)
	# the headlight of whatever is still out of sight
	_entry = Node3D.new()
	var reach: float = 4.5 if rail else 4.2
	var beam: MeshInstance3D = _beam(reach, 0.35 if rail else 0.22, 1.0 if rail else 0.55, Color(1.0, 0.9, 0.55, 1.0))
	beam.position.y = 0.1
	_entry.add_child(beam)
	var light := OmniLight3D.new()
	light.position = Vector3(0, 0.9, 1.2)
	light.light_color = Color("#ffe08a")
	light.light_energy = 2.6
	light.omni_range = 3.2
	_entry.add_child(light)
	_entry.visible = false
	add_child(_entry)
	set_process(false)


func _add_signal(at: Vector3, height: float) -> void:
	var post: Node3D = ArtLib.model("hazards/signal")
	post.position = at
	post.scale = Vector3(1.0, height, 1.0) if height < 1.0 else Vector3.ONE
	add_child(post)
	for lamp_name: String in ["LampA", "LampB"]:
		var lamp: Node3D = ArtLib.find(post, lamp_name)
		var mi: MeshInstance3D = ArtLib.meshes(lamp)[0]
		mi.material_override = _dark()
		_lamps.append(mi)


static func _dark() -> StandardMaterial3D:
	if _lamp_off == null:
		_lamp_off = StandardMaterial3D.new()
		_lamp_off.albedo_color = Color("#5a1d1a")
		_lamp_off.roughness = 0.35
	return _lamp_off


## state: &"idle", &"warning" or &"active"; direction: +1 or -1 along the lane.
func set_state(state: StringName, direction: int) -> void:
	_state = state
	_direction = -1 if direction < 0 else 1
	var warning: bool = state == &"warning"
	var busy: bool = warning or state == &"active"
	_overlay_node.visible = busy
	_overlay.set_shader_parameter(&"direction", float(_direction))
	_overlay.set_shader_parameter(&"arrows", 1.0 if warning else 0.0)
	_overlay.set_shader_parameter(&"wash", 0.3 if warning else 0.18)
	_entry.visible = warning
	var from: float = -_direction * (_half_length + (2.6 if _rail else 1.4))
	if _rail:
		_entry.position = Vector3(_centre, 0, from)
		_entry.rotation.y = 0.0 if _direction > 0 else PI
	else:
		_entry.position = Vector3(from, 0, _centre)
		_entry.rotation.y = PI / 2 * _direction
	if not busy:
		for lamp: MeshInstance3D in _lamps:
			lamp.material_override = _dark()
	set_process(busy)
	if not is_inside_tree():
		_swing(1.0)
		return
	var tween: Tween = create_tween()
	tween.tween_method(_swing, 0.0, 1.0, 0.6)


func _swing(t: float) -> void:
	var to: float = 0.0 if _state != &"idle" else 1.35
	for arm: Node3D in _arms:
		arm.rotation.x = to if t >= 1.0 else lerp_angle(arm.rotation.x, to, t)


func _process(delta: float) -> void:
	_time += delta
	var first: bool = fmod(_time, 0.5) < 0.25
	for i: int in _lamps.size():
		_lamps[i].material_override = ArtLib.material() if (i % 2 == 0) == first else _dark()
	_entry.scale = Vector3.ONE * (1.0 + 0.08 * sin(_time * 14.0))
