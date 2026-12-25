class_name EnvironmentArt extends Node3D
## Root of a level's surroundings. Reacts to the &"leak" and &"blackout" events.

var sun: DirectionalLight3D
var env: Environment
var lamps: Array[OmniLight3D] = []
var lamp_material: ShaderMaterial
var leak_root: Node3D
var hazard_signs: HazardVisuals

var _sun_energy: float
var _ambient_energy: float
var _sun_color: Color
var _tween: Tween
var _floaters: Array[Dictionary] = []
var _time: float = 0.0


func _ready() -> void:
	set_process(not _floaters.is_empty())


## Gentle endless bobbing for a prop group (boats, lanterns, foam).
func add_floater(node: Node3D, amplitude: Vector3, speed: float, phase: float) -> void:
	_floaters.append({"node": node, "at": node.position, "amp": amplitude, "speed": speed, "phase": phase})
	set_process(true)


func _process(delta: float) -> void:
	_time += delta
	for f: Dictionary in _floaters:
		(f.node as Node3D).position = f.at + (f.amp as Vector3) * sin(_time * float(f.speed) + float(f.phase))


func remember_lighting() -> void:
	_sun_energy = sun.light_energy
	_sun_color = sun.light_color
	_ambient_energy = env.ambient_light_energy
	for l: OmniLight3D in lamps:
		l.set_meta(&"energy", l.light_energy)


## &"idle", &"warning" or &"active"; direction +1 or -1 along the lane. No-op without a lane.
func set_hazard(state: StringName, direction: int = 1) -> void:
	if hazard_signs != null:
		hazard_signs.set_state(state, direction)


func set_event(event_id: StringName, active: bool) -> void:
	if event_id == &"leak":
		if leak_root != null:
			leak_root.visible = active
			for p: Node in leak_root.find_children("*", "CPUParticles3D", true, false):
				(p as CPUParticles3D).emitting = active
	elif event_id == &"blackout":
		_blackout(active)


## Lamps and signs go out; a cool moonlit fill keeps the kitchen readable.
func _blackout(on: bool) -> void:
	if _tween != null:
		_tween.kill()
	var sun_to: float = _sun_energy * (0.55 if on else 1.0)
	var color_to: Color = Color("#8fa8e8") if on else _sun_color
	var ambient_to: float = _ambient_energy * (0.72 if on else 1.0)
	var glow_to: float = 0.12 if on else 1.5
	if not is_inside_tree():
		sun.light_energy = sun_to
		sun.light_color = color_to
		env.ambient_light_energy = ambient_to
		lamp_material.set_shader_parameter(&"glow", glow_to)
		for l: OmniLight3D in lamps:
			l.light_energy = 0.0 if on else float(l.get_meta(&"energy"))
		return
	_tween = create_tween().set_parallel()
	_tween.tween_property(sun, ^"light_energy", sun_to, 0.25)
	_tween.tween_property(sun, ^"light_color", color_to, 0.25)
	_tween.tween_property(env, ^"ambient_light_energy", ambient_to, 0.25)
	_tween.tween_property(lamp_material, ^"shader_parameter/glow", glow_to, 0.2)
	for l: OmniLight3D in lamps:
		_tween.tween_property(l, ^"light_energy", 0.0 if on else float(l.get_meta(&"energy")), 0.2)
