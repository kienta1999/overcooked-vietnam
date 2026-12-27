class_name FireVisual extends Node3D
## The fire on one station, standing at its Top marker: a flat cartoon flame that faces the camera,
## the glow it throws on the counter and a little dark smoke. No light and no shadow, and every
## fire shares the same meshes and materials.

## size of the flame quad in metres (the flame itself is about 0.8 x 0.85) and how much is below 0
const QUAD := Vector2(1.2, 1.4)
const BELOW := 0.2
## size at the last bit of a fire, and how fast the shown strength follows the real one (per second)
const SMALLEST := 0.34
const EASE := 4.0

static var _flame_mesh: QuadMesh
static var _glow_mesh: PlaneMesh

var _flame: MeshInstance3D
var _glow: MeshInstance3D
var _smoke: CPUParticles3D
var _target: float = 1.0
var _shown: float = 0.0


func _init() -> void:
	name = "Fire"
	if _flame_mesh == null:
		_build_meshes()
	_flame = _part(_flame_mesh, "Flame")
	_glow = _part(_glow_mesh, "Glow")
	_glow.position.y = 0.03
	_smoke = _make_smoke()
	add_child(_smoke)
	_apply()


## 1 is a full fire, 0 is out. May be called every tick.
func set_strength(s: float) -> void:
	_target = clampf(s, 0.0, 1.0)
	if _target > 0.0:
		set_process(true)


## The strength on screen, which follows the one asked for.
func shown_strength() -> float:
	return _shown


func _ready() -> void:
	_apply()


func _process(delta: float) -> void:
	advance(delta)


## Also used by previews to reach a size without waiting.
func advance(delta: float) -> void:
	var was: float = _shown
	_shown = move_toward(_shown, _target, delta * EASE)
	if _shown != was:
		_apply()
	elif _target <= 0.0:
		set_process(false)


func _apply() -> void:
	var on: bool = _shown > 0.001
	_flame.visible = on
	_glow.visible = on
	if is_inside_tree():
		_smoke.emitting = _target > 0.0
	if on:
		var s: float = lerpf(SMALLEST, 1.0, _shown)
		# a dying fire gets low before it gets narrow
		_flame.scale = Vector3(lerpf(0.6, 1.0, _shown), s, 1.0)
		_glow.scale = Vector3(s, 1.0, s)


func _part(mesh: Mesh, label: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = label
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


## The thin dark smoke over the flame.
static func _make_smoke() -> CPUParticles3D:
	var p: CPUParticles3D = FxVisuals.steam_loop(Color(0.3, 0.25, 0.25))
	p.name = "Smoke"
	p.position.y = 0.72
	p.amount = 7
	p.lifetime = 1.2
	p.initial_velocity_min = 0.45
	p.initial_velocity_max = 0.65
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.0
	p.color_ramp = FxVisuals._fade(0.62)
	return p


static func _build_meshes() -> void:
	var flame := ShaderMaterial.new()
	flame.shader = load("res://assets/shaders/flame.gdshader") as Shader
	flame.set_shader_parameter(&"size", QUAD)
	flame.set_shader_parameter(&"below", BELOW)
	_flame_mesh = QuadMesh.new()
	_flame_mesh.size = QUAD
	_flame_mesh.center_offset = Vector3(0, QUAD.y / 2.0 - BELOW, 0)
	_flame_mesh.material = flame
	# the shader turns the quad to the camera, so it may stick out of its own box
	_flame_mesh.custom_aabb = AABB(Vector3(-0.8, -0.8, -0.8), Vector3(1.6, 2.2, 1.6))
	var glow := ShaderMaterial.new()
	glow.shader = load("res://assets/shaders/fire_glow.gdshader") as Shader
	glow.render_priority = -1
	_glow_mesh = PlaneMesh.new()
	_glow_mesh.size = Vector2(1.35, 1.35)
	_glow_mesh.material = glow
