class_name FireArt extends RefCounted
## Gets the flames, the extinguisher and its spray from Visuals, or plain shapes while they
## do not exist there. The effect of a fire going out is only asked for when the art does.

static var _made: Dictionary = {}


static func has_art(method: String) -> bool:
	if not _made.has(method):
		var visuals: Script = load("res://scripts/visual/visuals.gd")
		_made[method] = visuals.get_script_method_list().any(
				func(m: Dictionary) -> bool: return m.name == method)
	return _made[method]


## With set_strength(0..1).
static func flames() -> Node3D:
	return _art("fire") if has_art("fire") else FlameStub.new()


static func extinguisher() -> Node3D:
	return _art("extinguisher") if has_art("extinguisher") else BottleStub.new()


## With set_active(bool), pointing along +Z.
static func spray() -> Node3D:
	return _art("spray") if has_art("spray") else SprayStub.new()


static func effect(session: GameSession, fx_name: StringName, at: Vector3) -> void:
	if has_art("fire"):
		session.effect(fx_name, at)


static func _art(method: String) -> Node3D:
	return (load("res://scripts/visual/visuals.gd") as Script).call(StringName(method))


static func _part(mesh: Mesh, color: Color, at: Vector3) -> MeshInstance3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	var out := MeshInstance3D.new()
	out.mesh = mesh
	out.material_override = mat
	out.position = at
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return out


static func _cylinder(top: float, bottom: float, height: float) -> CylinderMesh:
	var out := CylinderMesh.new()
	out.top_radius = top
	out.bottom_radius = bottom
	out.height = height
	return out


class FlameStub extends Node3D:
	func _init() -> void:
		add_child(FireArt._part(FireArt._cylinder(0.0, 0.35, 0.8), Color("ff6a1f"), Vector3(0, 0.4, 0)))

	func set_strength(s: float) -> void:
		scale = Vector3.ONE * (0.3 + 0.7 * clampf(s, 0.0, 1.0))


class BottleStub extends Node3D:
	func _init() -> void:
		add_child(FireArt._part(FireArt._cylinder(0.12, 0.12, 0.42), Color("d92b23"), Vector3(0, 0.21, 0)))
		add_child(FireArt._part(FireArt._cylinder(0.04, 0.04, 0.1), Color("222226"), Vector3(0, 0.47, 0)))


class SprayStub extends Node3D:
	const PUFFS: int = 6

	func _init() -> void:
		var ball := SphereMesh.new()
		ball.radius = 0.5
		ball.height = 1.0
		for i: int in PUFFS:
			var s: float = float(i + 1) / PUFFS
			var puff: MeshInstance3D = FireArt._part(ball, Color(0.95, 0.97, 1.0), Vector3(0, 0.9 - 0.25 * s, 0.3 + 1.9 * s))
			puff.scale = Vector3.ONE * (0.12 + 0.3 * s)
			add_child(puff)
		visible = false

	func set_active(on: bool) -> void:
		visible = on
