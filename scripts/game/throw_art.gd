class_name ThrowArt extends RefCounted
## Gets the aim preview from Visuals.throw_marker, or plain dots while it does not exist.
## The effects of a throw come from the same place, so they are only asked for when it does.

static var _made_by_art: int = -1


static func has_art() -> bool:
	if _made_by_art < 0:
		_made_by_art = 0
		var visuals: Script = load("res://scripts/visual/visuals.gd")
		for m: Dictionary in visuals.get_script_method_list():
			if m.name == "throw_marker":
				_made_by_art = 1
	return _made_by_art == 1


static func marker(color: Color) -> Node3D:
	if has_art():
		return (load("res://scripts/visual/visuals.gd") as Script).call(&"throw_marker", color)
	var stub := Stub.new()
	stub.build(color)
	return stub


static func effect(session: GameSession, fx_name: StringName, at: Vector3) -> void:
	if has_art():
		session.effect(fx_name, at)


class Stub extends Node3D:
	const DOTS: int = 10

	var _dots: Array[MeshInstance3D] = []
	var _end: MeshInstance3D
	var _top: float = -1.0

	func build(color: Color) -> void:
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = color
		var dot := SphereMesh.new()
		dot.radius = 0.06
		dot.height = 0.12
		dot.material = mat
		var ring := TorusMesh.new()
		ring.inner_radius = 0.22
		ring.outer_radius = 0.3
		ring.material = mat
		for i: int in DOTS:
			_dots.append(_add(dot))
		_end = _add(ring)
		hide_path()

	func _add(mesh: Mesh) -> MeshInstance3D:
		var out := MeshInstance3D.new()
		out.mesh = mesh
		out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(out)
		return out

	## Extra height of the middle of the arc, so the dots follow the real flight.
	func set_peak(top: float) -> void:
		_top = top

	func show_path(from: Vector3, to: Vector3, kind: StringName) -> void:
		var top: float = _top if _top >= 0.0 else 0.35 + 0.1 * from.distance_to(to)
		for i: int in _dots.size():
			var s: float = float(i + 1) / (DOTS + 1)
			var at: Vector3 = from.lerp(to, s)
			at.y = ThrowSolver.height(from.y, to.y, top, s)
			_dots[i].position = at
			_dots[i].visible = kind != &"none"
		_end.position = to + Vector3(0, 0.05, 0)
		_end.visible = true
		visible = true

	func hide_path() -> void:
		visible = false
