class_name SprayVisual extends Node3D
## The jet of an extinguisher: chunky white foam along +Z, from hand height and a little downward,
## about 2.2 m long. Put it at the cook's feet. Nothing is drawn while it is off.

## where the foam leaves the nozzle
const NOZZLE := Vector3(0.0, 0.88, 0.5)
const LENGTH := 2.2
const AIM := Vector3(0.0, -0.1, 1.0)

static var _puff_mesh: SphereMesh

var _foam: CPUParticles3D
var _on: bool = false


func _init() -> void:
	name = "Spray"
	if _puff_mesh == null:
		var m := ShaderMaterial.new()
		m.shader = load("res://assets/shaders/foam.gdshader") as Shader
		_puff_mesh = SphereMesh.new()
		_puff_mesh.radius = 0.11
		_puff_mesh.height = 0.22
		_puff_mesh.radial_segments = 10
		_puff_mesh.rings = 6
		_puff_mesh.material = m
	_foam = CPUParticles3D.new()
	_foam.name = "Foam"
	_foam.mesh = _puff_mesh
	_foam.position = NOZZLE
	_foam.amount = 56
	_foam.lifetime = 0.46
	_foam.local_coords = false
	_foam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_foam.direction = AIM.normalized()
	_foam.spread = 15.0
	_foam.flatness = 0.45
	# fast out of the nozzle, slowing into a cloud at the far end
	_foam.initial_velocity_min = 5.4
	_foam.initial_velocity_max = 6.6
	_foam.damping_min = 4.0
	_foam.damping_max = 6.0
	_foam.gravity = Vector3(0, -0.6, 0)
	_foam.scale_amount_min = 0.75
	_foam.scale_amount_max = 1.25
	var grow := Curve.new()
	grow.max_value = 2.0
	grow.add_point(Vector2(0.0, 0.34))
	grow.add_point(Vector2(0.45, 1.15))
	grow.add_point(Vector2(1.0, 1.85))
	_foam.scale_amount_curve = grow
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.62, 1.0])
	fade.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.9), Color(1, 1, 1, 0)])
	_foam.color_ramp = fade
	_foam.emitting = false
	add_child(_foam)


func set_active(on: bool) -> void:
	if on == _on:
		return
	_on = on
	_foam.emitting = on


func is_active() -> bool:
	return _on
