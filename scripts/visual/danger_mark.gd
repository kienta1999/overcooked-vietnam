class_name DangerMark extends Node3D
## What is about to be hit. &"slam": a red ring on the floor that fills from the middle. &"breath": a
## flame sign that floats over a station. set_progress(0..1) is how close the blow is.

## Height of the sign over its station, whether the node stands on the floor or on the counter top.
const SIGN_OVER_FLOOR := 1.95
const SIGN_OVER_TOP := 1.05

var kind: StringName = &"slam"
var radius: float = 1.1

var _mat: ShaderMaterial
var _quad: MeshInstance3D
var _time: float = 0.0
var _progress: float = 0.0


func _init(mark_kind: StringName = &"slam", mark_radius: float = 1.1) -> void:
	kind = mark_kind
	radius = mark_radius
	name = "DangerMark"
	_mat = ShaderMaterial.new()
	_quad = MeshInstance3D.new()
	_quad.name = "Sign"
	_quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if kind == &"breath":
		add_to_group(&"breath_marks")
		_mat.shader = load("res://assets/shaders/flame_sign.gdshader") as Shader
		_mat.render_priority = 10
		var quad := QuadMesh.new()
		quad.size = Vector2(0.95, 0.95)
		_quad.mesh = quad
		_quad.position.y = SIGN_OVER_FLOOR
		_quad.custom_aabb = AABB(Vector3(-0.7, -0.7, -0.7), Vector3(1.4, 1.4, 1.4))
	else:
		_mat.shader = load("res://assets/shaders/slam_ring.gdshader") as Shader
		var plane := PlaneMesh.new()
		plane.size = Vector2.ONE * radius * 2.0
		_quad.mesh = plane
		_quad.position.y = 0.035
	_quad.material_override = _mat
	add_child(_quad)
	set_progress(0.0)


func set_progress(t: float) -> void:
	_progress = clampf(t, 0.0, 1.0)
	_mat.set_shader_parameter(&"progress", _progress)


func _ready() -> void:
	_place()


func _process(delta: float) -> void:
	_time += delta * (1.0 + 2.0 * _progress)
	_mat.set_shader_parameter(&"beat", _time)
	_place()


func _place() -> void:
	if kind != &"breath":
		return
	var base: float = SIGN_OVER_TOP if global_position.y > 0.5 else SIGN_OVER_FLOOR
	_quad.position.y = base + sin(_time * 5.0) * 0.07
	_quad.scale = Vector3.ONE * (1.0 + 0.1 * maxf(sin(_time * 10.0), 0.0))
