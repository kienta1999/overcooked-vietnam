class_name OgreVisual extends Node3D
## Chằn Tinh, seen from the chest up behind the kitchen. Origin on the floor, faces +Z, about 3.4 m
## to the tip of the topknot. All movement is made here; advance() steps it without a frame.

const ACTS: Array[StringName] = [&"slam", &"breath", &"call", &"roar", &"angry", &"eat", &"full", &"lost"]
## These two are how the level ends: the ogre stays in them.
const ENDINGS: Array[StringName] = [&"full", &"lost"]
const FLUSH: Array[float] = [0.0, 0.3, 0.68]
## Between the lips, in the head's own space.
const LIPS := Vector3(0.0, 0.12, 0.86)
## How long before the end of the warning the fire leaves the mouth, and how long it trails after.
const BLOW_LEAD := 0.4
const BLOW_TAIL := 0.3
const SLAM_DROP := 0.14
## His size against the model.
const SIZE := 1.1
const PUFFS := 34
const MAX_STREAMS := 3

var _head: Node3D
var _jaw: Node3D
var _mouth: Node3D
var _drool: Node3D
var _belly: Node3D
var _torso: Node3D
var _napkin: Node3D
var _eyes: Array[Node3D] = []
var _lids: Array[Node3D] = []
var _pupils: Array[Node3D] = []
var _brows: Array[Node3D] = []
var _cheeks: Array[Node3D] = []
var _arms: Array[Node3D] = []
var _fores: Array[Node3D] = []
var _rest: Dictionary = {}
var _mat: ShaderMaterial
var _vein: MeshInstance3D
var _snores: Array[Label3D] = []
var _fire: MultiMeshInstance3D

var _act: StringName = &""
var _act_time: float = 0.0
var _act_length: float = 0.0
var _time: float = 0.0
var _course: int = 0
var _flush: float = 0.0
var _hunger: float = 0.5
var _hunger_shown: float = 0.5
var _pose: Dictionary = {}
var _blink_in: float = 2.5
var _gaze := Vector2.ZERO
var _watch: Vector3 = Vector3.INF
var _targets: Array[Vector3] = []


func _init() -> void:
	name = "Ogre"
	var model: Node3D = ArtLib.model("boss/ogre")
	model.scale = Vector3.ONE * SIZE
	add_child(model)
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://assets/shaders/ogre_toon.gdshader") as Shader
	var casters: Array[String] = ["Torso", "Head", "Belly", "Jaw", "ArmL", "ArmR", "ForeL", "ForeR"]
	for mi: MeshInstance3D in ArtLib.meshes(model):
		mi.material_override = _mat
		if str(mi.name) not in casters:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_head = ArtLib.find(model, "Head")
	_jaw = ArtLib.find(model, "Jaw")
	_mouth = ArtLib.find(model, "Mouth")
	_drool = ArtLib.find(model, "Drool")
	_belly = ArtLib.find(model, "Belly")
	_torso = ArtLib.find(model, "Torso")
	_napkin = ArtLib.find(model, "Napkin")
	for side: String in ["L", "R"]:
		_eyes.append(ArtLib.find(model, "Eye" + side))
		_pupils.append(ArtLib.find(model, "Pupil" + side))
		_lids.append(ArtLib.find(model, "Lid" + side))
		_brows.append(ArtLib.find(model, "Brow" + side))
		_cheeks.append(ArtLib.find(model, "Cheek" + side))
		_arms.append(ArtLib.find(model, "Arm" + side))
		_fores.append(ArtLib.find(model, "Fore" + side))
	for n: Node3D in [_head, _jaw, _drool, _belly, _napkin, _pupils[0], _pupils[1], _brows[0], _brows[1]]:
		_rest[n] = n.position
	_vein = _make_vein()
	add_child(_vein)
	for i: int in 3:
		_snores.append(_make_snore(i))
		add_child(_snores[i])
	_fire = _make_fire()
	add_child(_fire)
	_pose = _idle_pose()
	_apply()


func set_course(i: int) -> void:
	_course = clampi(i, 0, FLUSH.size() - 1)


## 0 is full, 1 is starving; the shown value follows slowly.
func set_hunger(h: float) -> void:
	_hunger = clampf(h, 0.0, 1.0)


func play(act: StringName, seconds: float) -> void:
	if act not in ACTS:
		push_warning("unknown ogre act %s" % act)
		return
	# how the level ended is not interrupted, and a snack does not cut off a warning
	if _act in ENDINGS or (act == &"eat" and _act in [&"slam", &"breath", &"call", &"roar"]):
		return
	_act = act
	_act_time = 0.0
	_act_length = maxf(seconds, 0.1)
	_targets.clear()


func current_act() -> StringName:
	return _act


## How much of the current act is left, after the warning too.
func act_end(act: StringName, seconds: float) -> float:
	match act:
		&"slam":
			return seconds + 0.75
		&"breath":
			return seconds + 0.6
		&"call":
			return seconds + 0.3
		&"full", &"lost":
			return INF
	return seconds


## Between the lips, global.
func mouth() -> Vector3:
	return _global_of(_head) * LIPS


## A point to keep the eyes on; Vector3.INF goes back to following whoever carries something.
func watch(at: Vector3) -> void:
	_watch = at


func _process(delta: float) -> void:
	advance(delta)


func advance(delta: float) -> void:
	_time += delta
	_hunger_shown = lerpf(_hunger_shown, _hunger, 1.0 - exp(-3.0 * delta))
	if _act != &"":
		_act_time += delta
		if _act_time >= act_end(_act, _act_length):
			_act = &""
	_look(delta)
	_blink_in -= delta
	if _blink_in < 0.0:
		_blink_in = 2.2 + fposmod(_time * 1.37, 2.4)
	var target: Dictionary = _idle_pose()
	var rate: float = 9.0
	if _act != &"":
		rate = _act_pose(target)
	var k: float = 1.0 - exp(-rate * delta)
	for key: StringName in target:
		if target[key] is Vector3:
			_pose[key] = (_pose[key] as Vector3).lerp(target[key] as Vector3, k)
		else:
			_pose[key] = lerpf(float(_pose[key]), float(target[key]), k)
	var flush: float = FLUSH[_course] + (0.35 if _act == &"angry" or _act == &"lost" else 0.0)
	if _act == &"breath":
		flush += 0.2 * clampf(_act_time / _act_length, 0.0, 1.0)
	_flush = lerpf(_flush, flush, 1.0 - exp(-5.0 * delta))
	_apply()
	_apply_extras()


func _idle_pose() -> Dictionary:
	var breathe: float = sin(_time * 1.9)
	var hungry: float = smoothstep(0.4, 0.95, _hunger_shown)
	var full: float = 1.0 - _hunger_shown
	return {
		&"pitch": -0.34 + breathe * 0.015, &"yaw": _gaze.x * 0.22, &"roll": sin(_time * 0.63) * 0.035,
		&"rise": breathe * 0.022, &"swell": breathe * 0.014, &"lean": 0.0,
		&"jaw": 0.05 + hungry * (0.13 + 0.05 * sin(_time * 2.7)), &"wide": 1.0,
		# positive is angry (inner ends down), negative pleading
		&"brow": -0.2 * hungry + 0.03, &"lift": -0.02 * full + 0.03 * hungry,
		&"eyes": 1.0, &"puff": 0.0,
		&"arm_l": Vector3.ZERO, &"arm_r": Vector3.ZERO, &"fore_l": Vector3.ZERO, &"fore_r": Vector3.ZERO,
	}


## Writes the act over the idle pose and returns how quickly to move there.
func _act_pose(p: Dictionary) -> float:
	var t: float = _act_time
	var w: float = _act_length
	var rate: float = 11.0
	match _act:
		&"slam":
			# the fist goes up, hangs there and comes down at the end of the warning
			if t < w - SLAM_DROP:
				var wind: float = smoothstep(0.0, minf(0.5, w * 0.5), t)
				p[&"arm_r"] = Vector3(-1.38, 0.0, -0.3) * wind + Vector3(0, 0, sin(t * 26.0) * 0.03)
				p[&"fore_r"] = Vector3(-0.35, -0.2, 0.0) * wind
				p[&"arm_l"] = Vector3(-0.1, 0.0, 0.05)
				p[&"brow"] = 0.34
				p[&"jaw"] = 0.34
				p[&"yaw"] = -0.14
				p[&"roll"] = 0.09
				p[&"lean"] = -0.08
			elif t < w + 0.4:
				p[&"arm_r"] = Vector3(0.16, -0.12, 0.0)
				p[&"fore_r"] = Vector3(0.05, -0.1, 0.0)
				p[&"brow"] = 0.4
				p[&"jaw"] = 0.6
				p[&"rise"] = -0.14 * (1.0 - clampf((t - w) / 0.4, 0.0, 1.0))
				p[&"lean"] = 0.12
				rate = 30.0
		&"breath":
			if t < w - BLOW_LEAD:
				var in_: float = clampf(t / maxf(w - BLOW_LEAD, 0.1), 0.0, 1.0)
				p[&"pitch"] = -0.34 - 0.2 * in_
				p[&"rise"] = 0.16 * in_
				p[&"swell"] = 0.09 * in_
				p[&"puff"] = in_
				p[&"jaw"] = 0.12
				p[&"wide"] = 0.45
				p[&"brow"] = 0.28
				p[&"eyes"] = 1.0 - 0.45 * in_
				p[&"arm_l"] = Vector3(-0.25, 0.0, -0.12) * in_
				p[&"arm_r"] = Vector3(-0.25, 0.0, 0.12) * in_
				rate = 7.0
			elif t < w + BLOW_TAIL:
				p[&"pitch"] = -0.16
				p[&"yaw"] = _aim()
				p[&"lean"] = 0.16
				p[&"jaw"] = 0.85
				p[&"wide"] = 0.75
				p[&"puff"] = 0.6
				p[&"brow"] = 0.4
				p[&"eyes"] = 0.55
				rate = 22.0
		&"call":
			# points into the kitchen and shouts
			# a hand flung up and jabbed at the kitchen
			p[&"arm_l"] = Vector3(-0.95, -0.75, 0.3)
			p[&"fore_l"] = Vector3(0.1 + sin(t * 9.0) * 0.3, -0.15, 0.0)
			p[&"yaw"] = 0.14
			p[&"roll"] = -0.08
			p[&"jaw"] = 0.45 + 0.35 * absf(sin(t * 8.0))
			p[&"brow"] = 0.2
			p[&"lift"] = 0.08
			p[&"pitch"] = -0.26
			p[&"lean"] = 0.07
		&"roar":
			var shake: float = sin(t * 34.0) * (1.0 - smoothstep(w * 0.6, w, t))
			var out: float = smoothstep(0.0, 0.2, t) * (1.0 - smoothstep(w - 0.3, w, t))
			p[&"jaw"] = 1.0 * out
			p[&"wide"] = 1.08
			p[&"brow"] = 0.38
			p[&"eyes"] = 1.0 - 0.55 * out
			p[&"pitch"] = -0.34 - 0.1 * out
			p[&"yaw"] = shake * 0.07
			p[&"swell"] = 0.07 * out
			p[&"rise"] = 0.1 * out
			p[&"arm_l"] = Vector3(-0.95, 0.0, 0.34) * out
			p[&"arm_r"] = Vector3(-0.95, 0.0, -0.34) * out
			p[&"fore_l"] = Vector3(-0.4, 0.0, 0.0) * out
			p[&"fore_r"] = Vector3(-0.4, 0.0, 0.0) * out
			rate = 18.0
		&"angry":
			_bang(p, t, 7.0, 0.75)
			p[&"jaw"] = 0.4 + 0.25 * absf(sin(t * 7.0))
			p[&"brow"] = 0.46
			p[&"yaw"] = sin(t * 13.0) * 0.1
			p[&"puff"] = 0.5
		&"eat":
			var part: float = t / w
			if part < 0.22:
				p[&"jaw"] = 1.0
				p[&"pitch"] = -0.42
				rate = 34.0
			else:
				p[&"jaw"] = 0.3 * absf(sin((part - 0.22) * PI * 3.8))
				p[&"puff"] = 0.75
				p[&"eyes"] = 0.16
				p[&"lift"] = 0.08
				p[&"brow"] = -0.1
				p[&"roll"] = sin(part * PI * 4.0) * 0.07
				rate = 24.0
		&"full":
			var sleep: float = smoothstep(1.3, 2.1, t)
			var rub := Vector3(sin(t * 7.0) * 0.1, cos(t * 7.0) * 0.16, 0.0) * (1.0 - sleep)
			p[&"arm_r"] = Vector3(0.05, -0.28, 0.0) + rub * 0.5
			p[&"fore_r"] = Vector3(0.05, -0.95, 0.0) + rub
			p[&"arm_l"] = Vector3(0.04, 0.0, 0.0) * sleep
			p[&"eyes"] = 0.1
			p[&"lift"] = 0.07 * (1.0 - sleep)
			p[&"brow"] = -0.12
			p[&"puff"] = 0.45
			p[&"jaw"] = lerpf(0.32, 0.16 + 0.12 * maxf(sin(t * 2.0), 0.0), sleep)
			p[&"wide"] = lerpf(1.05, 0.6, sleep)
			p[&"pitch"] = lerpf(-0.42, -0.2, sleep)
			p[&"roll"] = lerpf(sin(t * 3.5) * 0.08, 0.27, sleep)
			p[&"yaw"] = 0.0
			p[&"rise"] = sin(t * 2.0) * 0.05 * sleep - 0.08 * sleep
			p[&"swell"] = maxf(sin(t * 2.0), 0.0) * 0.04
			rate = 5.0
		&"lost":
			var hard: float = 1.0 - 0.55 * smoothstep(2.5, 3.5, t)
			_bang(p, t, 9.0, 0.95 * hard)
			p[&"jaw"] = 0.45 + 0.4 * hard * absf(sin(t * 5.0))
			p[&"wide"] = 1.1
			p[&"brow"] = -0.3
			p[&"eyes"] = 0.3
			p[&"yaw"] = sin(t * 5.0) * 0.16 * hard
			p[&"pitch"] = -0.42
	return rate


## Both hands beating on the wall in turn.
func _bang(p: Dictionary, t: float, speed: float, height: float) -> void:
	var beat: float = sin(t * speed)
	p[&"arm_l"] = Vector3(-maxf(beat, 0.0) * height, 0.0, maxf(beat, 0.0) * 0.15)
	p[&"arm_r"] = Vector3(-maxf(-beat, 0.0) * height, 0.0, -maxf(-beat, 0.0) * 0.15)
	p[&"rise"] = -0.05 * (1.0 - absf(beat))


func _look(delta: float) -> void:
	var at: Vector3 = _watch
	if at == Vector3.INF and is_inside_tree():
		var best: float = INF
		for n: Node in get_tree().get_nodes_in_group(&"cook_visuals"):
			var cook := n as CharacterVisual
			if cook == null or not cook.is_carrying() or not cook.is_visible_in_tree():
				continue
			var d: float = cook.global_position.distance_squared_to(_global_of(self).origin)
			if d < best:
				best = d
				at = cook.global_position
	var want := Vector2(sin(_time * 0.47) * 0.5, sin(_time * 0.31) * 0.2)
	if at != Vector3.INF:
		var local: Vector3 = _global_of(self).affine_inverse() * at
		want = Vector2(clampf(local.x / 6.0, -1.0, 1.0), clampf(1.0 - local.z / 4.0, -1.0, 1.0))
	_gaze = _gaze.lerp(want, 1.0 - exp(-6.0 * delta))


## Head yaw towards the middle of what is about to burn.
func _aim() -> float:
	if _targets.is_empty():
		return 0.0
	var mid := Vector3.ZERO
	for at: Vector3 in _targets:
		mid += at
	var local: Vector3 = _global_of(self).affine_inverse() * (mid / _targets.size())
	return clampf(atan2(local.x, maxf(local.z, 1.0)), -0.7, 0.7)


func _apply() -> void:
	var full: float = 1.0 - _hunger_shown
	var jaw: float = clampf(float(_pose[&"jaw"]), 0.0, 1.0)
	var rise: float = float(_pose[&"rise"])
	var swell: float = float(_pose[&"swell"])
	var lean: float = float(_pose[&"lean"])
	_head.position = (_rest[_head] as Vector3) + Vector3(0.0, rise, lean)
	_head.rotation = Vector3(float(_pose[&"pitch"]), float(_pose[&"yaw"]), float(_pose[&"roll"]))
	_torso.scale = Vector3(1.0 + swell * 0.6, 1.0 + swell, 1.0 + swell)
	var fat := Vector3(0.9 + 0.32 * full, 0.92 + 0.22 * full, 0.82 + 0.5 * full) * (1.0 + swell * 1.5)
	_belly.scale = fat
	_belly.position = (_rest[_belly] as Vector3) + Vector3(0.0, rise * 0.3, 0.05 * full)
	_napkin.position = (_rest[_napkin] as Vector3) + Vector3(0.0, rise * 0.5, (fat.z - 1.0) * 0.3 + swell)
	_jaw.position = (_rest[_jaw] as Vector3) + Vector3(0.0, -0.34 * jaw, 0.05 * jaw)
	_mouth.scale = Vector3(float(_pose[&"wide"]), lerpf(0.16, 1.25, jaw), 1.0)
	_drool.position = (_rest[_drool] as Vector3) + Vector3(0.0, -0.34 * jaw, 0.05 * jaw)
	var lid: float = float(_pose[&"eyes"])
	if _blink_in < 0.12 and lid > 0.5:
		lid = 0.25
	var brow: float = float(_pose[&"brow"])
	for i: int in 2:
		var s: float = -1.0 if i == 0 else 1.0
		_eyes[i].scale = Vector3(1.0, lid, 1.0)
		_eyes[i].visible = lid > 0.2
		_lids[i].visible = lid <= 0.2
		_pupils[i].position = (_rest[_pupils[i]] as Vector3) + Vector3(_gaze.x * 0.075, -_gaze.y * 0.06, 0.0)
		_brows[i].rotation.z = s * brow
		_brows[i].position = (_rest[_brows[i]] as Vector3) + Vector3(0.0, float(_pose[&"lift"]), maxf(brow, 0.0) * 0.08)
		var cheek: float = 0.86 + 0.3 * full + 0.45 * float(_pose[&"puff"])
		_cheeks[i].scale = Vector3.ONE * cheek
	_arms[0].rotation = _pose[&"arm_l"]
	_arms[1].rotation = _pose[&"arm_r"]
	_fores[0].rotation = _pose[&"fore_l"]
	_fores[1].rotation = _pose[&"fore_r"]
	_mat.set_shader_parameter(&"flush_amount", minf(_flush, 0.82))


func _apply_extras() -> void:
	var sleeping: bool = _act == &"full" and _act_time > 1.6
	_drool.visible = _hunger_shown > 0.55 and float(_pose[&"jaw"]) < 0.55 and _act != &"full"
	_drool.scale = Vector3(1.0, 0.7 + 0.55 * fposmod(_time * 0.45, 1.0), 1.0)
	_vein.visible = _act == &"angry" or _act == &"lost"
	if _vein.visible:
		_vein.position = (_head.position + Vector3(0.95, 1.55, 0.55)) * SIZE
		_vein.scale = Vector3.ONE * (1.0 + 0.18 * absf(sin(_time * 9.0)))
	for i: int in _snores.size():
		var z: Label3D = _snores[i]
		z.visible = sleeping
		if sleeping:
			var f: float = fposmod(_act_time * 0.55 + i / 3.0, 1.0)
			z.position = Vector3(1.2 + f * 0.9 + sin(f * 7.0) * 0.1, 2.3 + f * 1.3, 0.9)
			z.scale = Vector3.ONE * (0.45 + 0.75 * f)
			z.modulate.a = 1.0 - smoothstep(0.7, 1.0, f)
			z.outline_modulate.a = z.modulate.a
	_blow()


## The stream of fire: puffs running along an arc from the mouth to each marked station. It gets
## there exactly when the warning ends.
func _blow() -> void:
	if _act == &"breath" and _act_time < _act_length and is_inside_tree():
		var marked: Array[Vector3] = []
		for n: Node in get_tree().get_nodes_in_group(&"breath_marks"):
			var mark := n as Node3D
			if mark != null and not mark.is_queued_for_deletion() and marked.size() < MAX_STREAMS:
				var at: Vector3 = mark.global_position
				marked.append(Vector3(at.x, 0.95, at.z))
		if not marked.is_empty():
			_targets = marked
	var since: float = _act_time - (_act_length - BLOW_LEAD)
	if _act != &"breath" or since < 0.0:
		_fire.visible = false
		return
	var reach: float = clampf(since / BLOW_LEAD, 0.0, 1.0)
	var tail: float = clampf((_act_time - _act_length) / BLOW_TAIL, 0.0, 1.0)
	var from: Vector3 = mouth()
	# with nothing marked it is breathed straight out over the counters
	var ends: Array[Vector3] = _targets
	if ends.is_empty():
		ends = [_global_of(self) * Vector3(0.0, 1.0, 3.0)]
	var mm: MultiMesh = _fire.multimesh
	var n: int = 0
	for s: int in ends.size():
		var to: Vector3 = ends[s]
		var bend: Vector3 = from.lerp(to, 0.45) + Vector3(0.0, 0.9, 0.5)
		for i: int in PUFFS:
			var u: float = (i + fposmod(_time * 9.0, 1.0)) / PUFFS
			if u > reach or u < tail:
				continue
			var at: Vector3 = from.lerp(bend, u).lerp(bend.lerp(to, u), u)
			at += Vector3(sin(i * 2.4 + _time * 23.0), cos(i * 3.1 + _time * 19.0), sin(i * 1.7)) * 0.11 * u
			var size: float = (0.34 + 0.56 * u) * (1.0 + 0.16 * sin(i * 5.3 + _time * 31.0))
			mm.set_instance_transform(n, Transform3D(Basis.from_scale(Vector3.ONE * size), at))
			mm.set_instance_color(n, Color(u, fposmod(i * 0.37, 1.0), 0.0))
			n += 1
	mm.visible_instance_count = n
	_fire.visible = n > 0


## global_transform that also works before the node is in a tree.
func _global_of(node: Node3D) -> Transform3D:
	var out: Transform3D = node.transform
	var up := node.get_parent() as Node3D
	while up != null:
		out = up.transform * out
		up = up.get_parent() as Node3D
	return out


static func _make_fire() -> MultiMeshInstance3D:
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var mat := ShaderMaterial.new()
	mat.shader = load("res://assets/shaders/fire_puff.gdshader") as Shader
	quad.material = mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = quad
	mm.instance_count = PUFFS * MAX_STREAMS
	mm.visible_instance_count = 0
	var out := MultiMeshInstance3D.new()
	out.name = "Breath"
	out.multimesh = mm
	out.top_level = true
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	out.custom_aabb = AABB(Vector3(-20, -2, -20), Vector3(40, 12, 40))
	out.visible = false
	return out


## The cartoon anger sign: four curved red strokes.
static func _make_vein() -> MeshInstance3D:
	var verts := PackedVector3Array()
	var idx := PackedInt32Array()
	for q: int in 4:
		var turn := Basis(Vector3.BACK, q * PI / 2.0)
		var base: int = verts.size()
		for i: int in 7:
			var a: float = PI + i / 6.0 * PI / 2.0
			var thick: float = 0.035 + 0.035 * sin(i / 6.0 * PI)
			var dir := Vector3(cos(a), sin(a), 0.0)
			var centre := Vector3(0.29, 0.29, 0.0)
			verts.append(turn * (centre + dir * (0.21 - thick)))
			verts.append(turn * (centre + dir * (0.21 + thick)))
		for i: int in 6:
			var a: int = base + i * 2
			idx.append_array([a, a + 1, a + 3, a, a + 3, a + 2])
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale = true
	m.albedo_color = Color("#ff3b2f")
	var out := MeshInstance3D.new()
	out.name = "Vein"
	out.mesh = mesh
	out.material_override = m
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	out.visible = false
	return out


static func _make_snore(i: int) -> Label3D:
	var z := Label3D.new()
	z.name = "Snore%d" % i
	z.text = "Z"
	z.font = load("res://assets/fonts/world/Baloo2-wght.ttf") as Font
	z.font_size = 110
	z.outline_size = 30
	z.pixel_size = 0.006
	z.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	z.modulate = Color("#dff3ff")
	z.outline_modulate = Color("#27305c")
	z.double_sided = false
	z.visible = false
	return z
