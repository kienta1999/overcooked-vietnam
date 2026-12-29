class_name FxVisuals extends RefCounted
## Pooled stylised particle effects. `at` is in the parent's local space.

const POOL_SIZE: int = 6

static var _puff_tex: Texture2D
static var _meshes: Dictionary = {}


static func play(fx_name: StringName, parent: Node3D, at: Vector3) -> void:
	if parent == null:
		return
	var meta: StringName = StringName("fx_%s" % fx_name)
	var pool: Array = parent.get_meta(meta, [])
	var p: CPUParticles3D = null
	for c: Variant in pool:
		if is_instance_valid(c) and not (c as CPUParticles3D).emitting:
			p = c
			break
	if p == null:
		if pool.size() >= POOL_SIZE:
			p = pool.pop_front()
		else:
			p = _burst(fx_name)
			if p == null:
				return
			parent.add_child(p)
		pool.append(p)
		parent.set_meta(meta, pool)
	p.position = at
	p.reset_physics_interpolation()
	p.restart()
	p.emitting = true


## Continuous steam or smoke for a station; toggle with `emitting`.
## `strong` is the thick plume of the steamer, rising from a ring so the food stays visible.
static func steam_loop(tint: Color, strong: bool = false) -> CPUParticles3D:
	var p := _base(_puff(tint.darkened(0.06), 0.3 if strong else 0.26), 14 if strong else 6, 1.4)
	p.one_shot = false
	p.explosiveness = 0.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.13
	p.direction = Vector3.UP
	p.spread = 12.0
	p.initial_velocity_min = 0.25
	p.initial_velocity_max = 0.45
	p.gravity = Vector3(0, 0.12, 0)
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.1
	p.scale_amount_curve = _curve([0.35, 1.0, 1.35])
	p.color_ramp = _fade(0.34)
	if strong:
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
		p.emission_ring_axis = Vector3.UP
		p.emission_ring_radius = 0.34
		p.emission_ring_inner_radius = 0.24
		p.emission_ring_height = 0.05
		p.initial_velocity_min = 0.45
		p.initial_velocity_max = 0.7
		p.color_ramp = _fade(0.55)
	p.emitting = false
	return p


static func _burst(fx_name: StringName) -> CPUParticles3D:
	var p: CPUParticles3D
	match fx_name:
		&"chop":
			p = _base(_solid("chip", Color.WHITE), 9, 0.45)
			p.color = Color("#a9d65c")
			p.color_initial_ramp = _ramp([Color("#8fcf4a"), Color("#f4e7b0"), Color("#e2604a")])
			_throw(p, 1.0, 2.2, 55.0, Vector3(0, -8, 0))
			p.particle_flag_rotate_y = true
		&"splash":
			p = _base(_solid("drop", Color("#bdeeff")), 14, 0.5)
			_throw(p, 0.9, 2.0, 50.0, Vector3(0, -7, 0))
		&"coins":
			p = _base(_solid("coin", Color("#ffc62e")), 10, 0.9)
			_throw(p, 2.0, 3.2, 30.0, Vector3(0, -6.5, 0))
			p.angle_min = 0.0
			p.angle_max = 360.0
		&"steam":
			p = _base(_puff(Color(0.93, 0.95, 0.97), 0.3), 7, 0.9)
			_throw(p, 0.4, 0.9, 30.0, Vector3(0, 0.3, 0))
			p.color_ramp = _fade(0.7)
		&"smoke":
			p = _base(_puff(Color(0.28, 0.26, 0.27), 0.45), 9, 1.2)
			_throw(p, 0.3, 0.8, 28.0, Vector3(0, 0.45, 0))
			p.color_ramp = _fade(0.85)
		&"dash":
			p = _base(_puff(Color(0.93, 0.87, 0.76), 0.34), 7, 0.4)
			_throw(p, 0.4, 1.1, 80.0, Vector3(0, -0.2, 0))
			p.color_ramp = _fade(0.8)
		&"land":
			p = _base(_puff(Color(0.95, 0.89, 0.78), 0.24), 10, 0.4)
			_ring(p, 0.14, 0.9, 1.2)
			p.color_ramp = _fade(0.9)
		&"catch":
			p = _base(_solid("line", Color("#fff3a0")), 8, 0.24)
			_ring(p, 0.42, 1.5, 1.9)
			p.particle_flag_align_y = true
		&"slam":
			# the dust thrown out under the ogre's fist
			p = _base(_puff(Color(0.93, 0.85, 0.7), 0.6), 26, 0.6)
			_ring(p, 0.8, 2.2, 3.4)
			p.damping_min = 3.0
			p.damping_max = 4.5
			p.color_ramp = _fade(0.95)
		&"poof":
			p = _base(_puff(Color(1.0, 0.97, 0.9), 0.42), 12, 0.55)
			_throw(p, 0.8, 1.6, 180.0, Vector3.ZERO)
			p.damping_min = 2.0
			p.damping_max = 3.0
			p.color_ramp = _fade(0.9)
		&"fire_out":
			# the hiss of steam where a fire was: bigger and slower than a poof
			p = _base(_puff(Color(0.96, 0.98, 1.0), 0.56), 18, 1.1)
			_throw(p, 0.6, 1.5, 65.0, Vector3(0, 0.7, 0))
			p.emission_sphere_radius = 0.24
			p.damping_min = 1.2
			p.damping_max = 2.0
			p.color_ramp = _fade(0.95)
		_:
			push_warning("unknown fx %s" % fx_name)
			return null
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.15
	p.scale_amount_curve = _curve([0.8, 1.0, 0.25] if fx_name in [&"chop", &"splash", &"coins", &"catch"] else [0.45, 1.0, 1.3])
	return p


static func _base(mesh: Mesh, amount: int, lifetime: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.mesh = mesh
	p.amount = amount
	p.lifetime = lifetime
	p.one_shot = true
	p.explosiveness = 0.9
	p.local_coords = false
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.emitting = false
	return p


static func _throw(p: CPUParticles3D, v0: float, v1: float, spread: float, gravity: Vector3) -> void:
	p.direction = Vector3.UP
	p.spread = spread
	p.initial_velocity_min = v0
	p.initial_velocity_max = v1
	p.gravity = gravity
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.1


## Outward from a flat ring of `radius`, losing speed.
static func _ring(p: CPUParticles3D, radius: float, v0: float, v1: float) -> void:
	p.explosiveness = 1.0
	p.direction = Vector3.RIGHT
	p.spread = 180.0
	p.flatness = 1.0
	p.initial_velocity_min = v0
	p.initial_velocity_max = v1
	p.gravity = Vector3.ZERO
	p.damping_min = 3.0
	p.damping_max = 4.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	p.emission_ring_axis = Vector3.UP
	p.emission_ring_radius = radius
	p.emission_ring_inner_radius = radius * 0.8
	p.emission_ring_height = 0.02


static func _puff(tint: Color, size: float) -> Mesh:
	var key: String = "puff%s%.2f" % [tint.to_html(), size]
	if _meshes.has(key):
		return _meshes[key]
	if _puff_tex == null:
		var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
		for y: int in 64:
			for x: int in 64:
				var d: float = Vector2(x - 31.5, y - 31.5).length() / 31.5
				var a: float = 1.0 - smoothstep(0.55, 1.0, d)
				var light: float = 1.0 - 0.16 * clampf((y - 20.0) / 40.0, 0.0, 1.0)
				img.set_pixel(x, y, Color(light, light, light, a))
		_puff_tex = ImageTexture.create_from_image(img)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	# Without this, particles not yet emitted (scale 0) are drawn full size as black discs.
	m.billboard_keep_scale = true
	m.vertex_color_use_as_albedo = true
	m.albedo_color = tint
	m.albedo_texture = _puff_tex
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	q.material = m
	_meshes[key] = q
	return q


static func _solid(kind: String, tint: Color) -> Mesh:
	if _meshes.has(kind):
		return _meshes[kind]
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.albedo_color = tint
	m.roughness = 0.35
	m.emission_enabled = true
	m.emission = tint if kind != "chip" else Color.BLACK
	m.emission_energy_multiplier = 0.25
	var mesh: PrimitiveMesh
	match kind:
		"chip":
			var b := BoxMesh.new()
			b.size = Vector3(0.07, 0.03, 0.05)
			mesh = b
		"drop":
			var s := SphereMesh.new()
			s.radius = 0.035
			s.height = 0.07
			s.radial_segments = 8
			s.rings = 4
			mesh = s
		"line":
			var stroke := BoxMesh.new()
			stroke.size = Vector3(0.055, 0.26, 0.055)
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mesh = stroke
		_:
			var c := CylinderMesh.new()
			c.top_radius = 0.085
			c.bottom_radius = 0.085
			c.height = 0.028
			c.radial_segments = 14
			c.rings = 1
			m.metallic = 0.6
			mesh = c
	mesh.material = m
	_meshes[kind] = mesh
	return mesh


static func _curve(values: Array) -> Curve:
	var c := Curve.new()
	c.max_value = 2.0
	for i: int in values.size():
		c.add_point(Vector2(float(i) / (values.size() - 1), values[i]))
	return c


static func _fade(peak: float) -> Gradient:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.15, 0.6, 1.0])
	g.colors = PackedColorArray([
		Color(1, 1, 1, 0), Color(1, 1, 1, peak), Color(1, 1, 1, peak * 0.6), Color(1, 1, 1, 0)])
	return g


static func _ramp(colors: Array) -> Gradient:
	var g := Gradient.new()
	var offsets := PackedFloat32Array()
	for i: int in colors.size():
		offsets.append(float(i) / (colors.size() - 1))
	g.offsets = offsets
	g.colors = PackedColorArray(colors)
	return g
