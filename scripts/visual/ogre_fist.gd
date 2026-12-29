class_name OgreFist extends Node3D
## The fist of one slam. Origin where the knuckles meet the floor. strike() starts it: a shadow
## grows, the fist lands exactly at the end of the warning, stays, goes up and the node frees itself.

signal landed

const DROP := 0.3
const HOLD := 0.35
const RISE := 0.35
const HEIGHT := 8.0

var _fist: Node3D
var _mat: ShaderMaterial
var _shadow: MeshInstance3D
var _warning: float = 1.0
var _time: float = -1.0
var _down: bool = false


func _init() -> void:
	name = "OgreFist"
	_fist = ArtLib.model("boss/fist")
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://assets/shaders/ogre_toon.gdshader") as Shader
	for mi: MeshInstance3D in ArtLib.meshes(_fist):
		mi.material_override = _mat
	_fist.scale = Vector3.ONE * 1.12
	_fist.visible = false
	add_child(_fist)
	_shadow = _make_shadow()
	add_child(_shadow)


## The skin of the ogre in this course.
func set_course(i: int) -> void:
	_mat.set_shader_parameter(&"flush_amount", OgreVisual.FLUSH[clampi(i, 0, OgreVisual.FLUSH.size() - 1)])


func strike(warning: float) -> void:
	_warning = maxf(warning, 0.05)
	_time = 0.0
	_down = false
	_update()


## Height of the knuckles over the floor.
func height() -> float:
	return _fist.position.y


func _process(delta: float) -> void:
	advance(delta)


func advance(delta: float) -> void:
	if _time < 0.0:
		return
	_time += delta
	_update()
	if not _down and _time >= _warning:
		_down = true
		_impact()
	if _time >= _warning + HOLD + RISE:
		_time = -1.0
		queue_free()


func _update() -> void:
	var drop: float = minf(DROP, _warning)
	var y: float = HEIGHT
	var shown: bool = _time >= _warning - drop
	var squash := Vector3.ONE
	if _time < _warning:
		var f: float = clampf((_time - (_warning - drop)) / drop, 0.0, 1.0)
		y = HEIGHT * (1.0 - f * f * f)
	elif _time < _warning + HOLD:
		y = 0.0
		var s: float = clampf(1.0 - (_time - _warning) / 0.18, 0.0, 1.0)
		squash = Vector3(1.0 + 0.16 * s, 1.0 - 0.2 * s, 1.0 + 0.16 * s)
	else:
		var f: float = clampf((_time - _warning - HOLD) / RISE, 0.0, 1.0)
		y = HEIGHT * f * f
	_fist.visible = shown
	_fist.position = Vector3(0.0, y, -y * 0.3)
	_fist.scale = squash * 1.12
	var grow: float = clampf(_time / _warning, 0.0, 1.0)
	_shadow.scale = Vector3.ONE * lerpf(0.25, 1.0, grow)
	_shadow.transparency = 1.0 - clampf(lerpf(0.35, 1.0, grow) * (1.0 - y / HEIGHT if _time > _warning else 1.0), 0.0, 1.0)


func _impact() -> void:
	landed.emit()
	if not is_inside_tree():
		return
	FxVisuals.play(&"slam", self, Vector3(0.0, 0.12, 0.0))
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera != null and camera.has_method(&"shake"):
		camera.call(&"shake")


static func _make_shadow() -> MeshInstance3D:
	var plane := PlaneMesh.new()
	plane.size = Vector2(2.0, 2.0)
	var fade := GradientTexture2D.new()
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.7, 1.0])
	ramp.colors = PackedColorArray([Color(0.04, 0.02, 0.08, 0.62), Color(0.04, 0.02, 0.08, 0.55), Color(0, 0, 0, 0)])
	fade.gradient = ramp
	fade.fill = GradientTexture2D.FILL_RADIAL
	fade.fill_from = Vector2(0.5, 0.5)
	fade.fill_to = Vector2(1.0, 0.5)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = fade
	var out := MeshInstance3D.new()
	out.name = "Shadow"
	out.mesh = plane
	out.material_override = m
	out.position.y = 0.025
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return out
