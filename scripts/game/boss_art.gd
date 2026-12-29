class_name BossArt extends RefCounted
## Gets the ogre, its fist and the danger marks from Visuals, or plain shapes while they do
## not exist there.


static func ogre() -> Node3D:
	return _art("ogre", []) if FireArt.has_art("ogre") else OgreStub.new()


## With strike(warning): comes down at the end of the warning and frees itself.
static func fist() -> Node3D:
	return _art("ogre_fist", []) if FireArt.has_art("ogre_fist") else FistStub.new()


## &"slam" or &"breath", with set_progress(0..1).
static func mark(kind: StringName, radius: float) -> Node3D:
	if FireArt.has_art("danger_mark"):
		return _art("danger_mark", [kind, radius])
	var stub := MarkStub.new()
	stub.build(kind, radius)
	return stub


static func _art(method: String, args: Array) -> Node3D:
	return (load("res://scripts/visual/visuals.gd") as Script).callv(StringName(method), args)


class OgreStub extends Node3D:
	var _head: MeshInstance3D

	func _init() -> void:
		var ball := SphereMesh.new()
		ball.radius = 1.3
		ball.height = 2.6
		_head = FireArt._part(ball, Color("6b7a3a"), Vector3(0, 1.8, 0))
		add_child(_head)
		for x: float in [-0.45, 0.45]:
			var eye: MeshInstance3D = FireArt._part(ball, Color("1c1c1c"), Vector3(x, 2.1, 1.2))
			eye.scale = Vector3.ONE * 0.12
			add_child(eye)

	func set_course(i: int) -> void:
		(_head.material_override as StandardMaterial3D).albedo_color = Color("6b7a3a").lerp(Color("a4432a"), i / 2.0)

	func set_hunger(_h: float) -> void:
		pass

	func play(_act: StringName, _seconds: float) -> void:
		pass

	func mouth() -> Vector3:
		return global_position + Vector3(0, 1.4, 1.2)


class FistStub extends Node3D:
	const HIGH: float = 3.0
	const STAY: float = 0.35

	var _fist: MeshInstance3D
	var _warning: float = 0.0
	var _time: float = 0.0

	func set_course(_i: int) -> void:
		pass

	func strike(warning: float) -> void:
		var box := BoxMesh.new()
		box.size = Vector3(1.2, 0.9, 1.2)
		_fist = FireArt._part(box, Color("6b7a3a"), Vector3(0, HIGH, 0))
		add_child(_fist)
		_warning = warning
		_time = 0.0

	func _physics_process(delta: float) -> void:
		if _fist == null:
			return
		_time += delta
		# Down during the last quarter second of the warning.
		var down: float = clampf((_time - _warning + 0.25) / 0.25, 0.0, 1.0)
		var up: float = clampf((_time - _warning - STAY) / 0.25, 0.0, 1.0)
		_fist.position.y = 0.45 + HIGH * maxf(1.0 - down, up)
		_fist.visible = down > 0.0
		if up >= 1.0:
			queue_free()


class MarkStub extends Node3D:
	var _shape: MeshInstance3D

	func build(kind: StringName, radius: float) -> void:
		if kind == &"slam":
			var ring := TorusMesh.new()
			ring.inner_radius = radius - 0.12
			ring.outer_radius = radius
			_shape = FireArt._part(ring, Color("e02a1e"), Vector3(0, 0.05, 0))
		else:
			_shape = FireArt._part(FireArt._cylinder(0.0, 0.2, 0.45), Color("ff8a1f"), Vector3(0, 0.6, 0))
		add_child(_shape)

	func set_progress(t: float) -> void:
		_shape.scale = Vector3.ONE * (0.8 + 0.2 * clampf(t, 0.0, 1.0))
