class_name CharacterVisual extends Node3D
## Cook character with procedural animation. Faces +Z, about 1.4 m tall.

var hand: Marker3D

const LOOKS: int = 8
const SIZE: float = 1.08
const THROW_TIME: float = 0.25
const CATCH_TIME: float = 0.25
## Where the item sits when the hands are just carrying.
const HAND_REST := Vector3(0.0, 0.72, 0.54)
## The item above the head at the top of a catch.
const HAND_CATCH := Vector3(0.0, 1.95, -0.15)
## The fist, seen from the right shoulder, and where the raised item sits from there:
## out and up, clear of the big head and hats at any facing.
const FIST := Vector3(0.07, -0.32, 0.04)
const ITEM_OFF := Vector3(0.14, 0.14, 0.0)

## The extinguisher while spraying: low in front of the chest, tipped towards the fire.
const HAND_SPRAY := Vector3(0.0, 0.5, 0.56)
const SPRAY_TILT := 0.42

# arm and body angles of the throw: drawn back beside the head, overhead, flung forward
const BACK_ARM := Vector3(-0.35, 0.0, 2.35)
const OVER_ARM := Vector3(-2.6, 0.0, 0.95)
const AHEAD_ARM := Vector3(-1.5, 0.0, 0.3)

var _rig: Node3D
var _body: Node3D
var _head: Node3D
var _eyes: Array[Node3D] = []
var _arm_l: Node3D
var _arm_r: Node3D
var _leg_l: Node3D
var _leg_r: Node3D
var _knife: Node3D
var _sponge: Node3D

var _speed: float = 0.0
var _speed_smooth: float = 0.0
var _action: StringName = &""
var _carrying: bool = false
var _carry_blend: float = 0.0
var _time: float = 0.0
var _phase: float = 0.0
var _dash: float = 0.0
var _cheer: float = 0.0
var _aiming: bool = false
var _aim_blend: float = 0.0
var _throw: float = 0.0
var _catch: float = 0.0
var _hit: float = 0.0
var _hit_total: float = 0.0
var _spray_blend: float = 0.0
var _stars: Node3D
var _blink_in: float = 2.0
var _body_base: Vector3
var _head_base: Vector3


func _init(index: int = 0, seat: int = -1) -> void:
	hand = Marker3D.new()
	hand.name = "Hand"
	hand.position = HAND_REST
	# the boss keeps its eyes on whoever carries something
	add_to_group(&"cook_visuals")
	var look: int = posmod(index, LOOKS)
	var shirt: int = posmod(look if seat < 0 else seat, ArtLib.SHIRTS.size())
	_rig = ArtLib.model("characters/char_%d" % look, ArtLib.seat_material(shirt))
	_rig.scale = Vector3.ONE * SIZE
	add_child(_rig)
	add_child(hand)
	_body = ArtLib.find(_rig, "Body")
	_head = ArtLib.find(_rig, "Head")
	_eyes = [ArtLib.find(_rig, "EyeL"), ArtLib.find(_rig, "EyeR")]
	_arm_l = ArtLib.find(_rig, "ArmL")
	_arm_r = ArtLib.find(_rig, "ArmR")
	_leg_l = ArtLib.find(_rig, "LegL")
	_leg_r = ArtLib.find(_rig, "LegR")
	_knife = ArtLib.find(_rig, "Knife")
	_sponge = ArtLib.find(_rig, "Sponge")
	_body_base = _body.position
	_head_base = _head.position
	_knife.owner = null
	_sponge.owner = null
	_knife.reparent(_arm_r, false)
	_knife.position = Vector3(0.1, -0.31, 0.06)
	_sponge.reparent(_arm_r, false)
	_sponge.position = Vector3(0.08, -0.34, 0.08)
	_knife.visible = false
	_sponge.visible = false
	_time = index * 0.73
	_blink_in = 1.0 + index * 0.6


func set_motion(speed01: float) -> void:
	_speed = clampf(speed01, 0.0, 1.0)


func set_action(a: StringName) -> void:
	_action = a
	if _knife != null:
		_knife.visible = a == &"chop"
		_sponge.visible = a == &"wash"


func set_carrying(on: bool) -> void:
	_carrying = on


func is_carrying() -> bool:
	return _carrying


func play_dash() -> void:
	_dash = 0.25


## Arm with the item drawn back beside the head while on.
func set_aiming(on: bool) -> void:
	_aiming = on


func play_throw() -> void:
	_throw = THROW_TIME
	_aiming = false
	_aim_blend = 0.0
	_catch = 0.0


func play_catch() -> void:
	_catch = CATCH_TIME
	_throw = 0.0


## Knocked over for `seconds`: falls on the back, sees stars, gets up. Overrides every other pose.
func play_hit(seconds: float) -> void:
	_hit_total = maxf(seconds, 0.3)
	_hit = _hit_total
	_cheer = 0.0
	_dash = 0.0
	_aiming = false
	_aim_blend = 0.0
	_throw = 0.0
	_catch = 0.0
	if _stars == null:
		_stars = _make_stars()
		add_child(_stars)


func is_hit() -> bool:
	return _hit > 0.0


func cheer() -> void:
	_cheer = 1.4
	_aiming = false


func _process(delta: float) -> void:
	advance(delta)


## Steps the animation; also used by previews to freeze a pose.
func advance(delta: float) -> void:
	_time += delta
	var k: float = 1.0 - exp(-14.0 * delta)
	_speed_smooth = lerpf(_speed_smooth, _speed, k)
	_carry_blend = lerpf(_carry_blend, 1.0 if _carrying else 0.0, k)
	_phase += delta * lerpf(6.0, 15.0, _speed_smooth)
	var run: float = smoothstep(0.02, 0.35, _speed_smooth)
	var idle: float = 1.0 - run
	var step: float = sin(_phase)
	var breathe: float = sin(_time * 2.4)

	var body_pos: Vector3 = _body_base
	var body_rot := Vector3.ZERO
	var body_scale := Vector3.ONE
	# the head tips back a little so faces read from the high camera
	var head_rot := Vector3(-0.22 + sin(_time * 1.1) * 0.03 * idle, sin(_time * 0.7) * 0.12 * idle, 0.0)
	body_pos.y += breathe * 0.008 * idle + absf(cos(_phase)) * 0.055 * run
	body_scale.y += breathe * 0.012 * idle
	body_rot.x = 0.17 * run * _speed_smooth
	body_rot.z = step * 0.07 * run
	head_rot.x -= 0.12 * run

	var leg_l := step * 0.85 * run
	var leg_r := -step * 0.85 * run
	var arm_l := Vector3(-step * 0.8 * run, 0.0, -0.10 - 0.015 * breathe)
	var arm_r := Vector3(step * 0.8 * run, 0.0, 0.10 + 0.015 * breathe)

	if _carry_blend > 0.001:
		arm_l = arm_l.lerp(Vector3(-1.45, 0.0, 0.16), _carry_blend)
		arm_r = arm_r.lerp(Vector3(-1.45, 0.0, -0.16), _carry_blend)

	match _action:
		&"chop":
			var c: float = fposmod(_time * 3.2, 1.0)
			var lift: float = c / 0.7 if c < 0.7 else 1.0 - (c - 0.7) / 0.3
			arm_r = Vector3(-0.85 - lift * 0.9, 0.0, -0.05)
			arm_l = Vector3(-1.0, 0.0, 0.28)
			body_rot.x = 0.16 - lift * 0.05
			head_rot.x = -0.05
		&"wash":
			var w: float = _time * 11.0
			arm_r = Vector3(-1.05 + sin(w) * 0.16, 0.0, -0.18 + cos(w) * 0.2)
			arm_l = Vector3(-1.05, 0.0, 0.25)
			body_rot.x = 0.2
			body_rot.z += sin(w) * 0.03
			head_rot.x = -0.05
		&"roll":
			var r: float = sin(_time * 6.0)
			arm_l = Vector3(-1.05 + r * 0.3, 0.0, 0.18)
			arm_r = Vector3(-1.05 + r * 0.3, 0.0, -0.18)
			body_rot.x = 0.15 + r * 0.06
			head_rot.x = -0.05

	# both hands on the extinguisher, which kicks a little; the legs still walk
	_spray_blend = lerpf(_spray_blend, 1.0 if _action == &"spray" else 0.0, 1.0 - exp(-20.0 * delta))
	if _spray_blend < 0.002:
		_spray_blend = 0.0
	var shake := Vector3(sin(_time * 47.0), sin(_time * 61.0), sin(_time * 39.0)) * 0.011 * _spray_blend
	if _spray_blend > 0.0:
		arm_l = arm_l.lerp(Vector3(-1.2 + shake.y * 3.0, 0.0, 0.42), _spray_blend)
		arm_r = arm_r.lerp(Vector3(-1.2 + shake.y * 3.0, 0.0, -0.42), _spray_blend)
		body_rot.x = lerpf(body_rot.x, 0.14, _spray_blend)
		body_rot.z += shake.x * 2.0
		head_rot.x = lerpf(head_rot.x, -0.14, _spray_blend)

	# aim, throw and catch lie over walking and carrying; `held_at` is where the item goes
	var held_at := HAND_REST
	var held_weight: float = 0.0
	var body_twist: float = 0.0
	var lean: float = 0.0
	var stretch := Vector2.ZERO  # left and right arm
	_aim_blend = lerpf(_aim_blend, 1.0 if _aiming else 0.0, 1.0 - exp(-20.0 * delta))
	if _aim_blend < 0.002:
		_aim_blend = 0.0
	var throwing: float = 0.0
	if _throw > 0.0:
		_throw = maxf(_throw - delta, 0.0)
		throwing = 1.0 - _throw / THROW_TIME
	var pose: float = maxf(_aim_blend, 1.0 - smoothstep(0.6, 1.0, throwing) if throwing > 0.0 else 0.0)
	if pose > 0.0:
		var swing_arm: Vector3 = BACK_ARM
		var twist: float = 0.4
		var tilt: float = -0.22
		if throwing > 0.0:
			var up: float = clampf(throwing / 0.25, 0.0, 1.0)
			var down: float = clampf((throwing - 0.25) / 0.3, 0.0, 1.0)
			swing_arm = BACK_ARM.lerp(OVER_ARM, up).lerp(AHEAD_ARM, down)
			var swing: float = smoothstep(0.05, 0.55, throwing)
			twist = lerpf(0.4, -0.35, swing)
			tilt = lerpf(-0.22, 0.4, swing)
		arm_r = arm_r.lerp(swing_arm, pose)
		arm_l = arm_l.lerp(Vector3(-1.55, 0.0, -0.4) if throwing < 0.3 else Vector3(-0.5, 0.0, -0.6), pose)
		body_twist = twist * pose
		lean = tilt * pose
		stretch.y = 0.6 * pose
		leg_l = lerpf(leg_l, -0.4, pose)
		leg_r = lerpf(leg_r, 0.4, pose)
		held_weight = _aim_blend
	if _catch > 0.0:
		_catch = maxf(_catch - delta, 0.0)
		var c: float = 1.0 - _catch / CATCH_TIME
		var up: float = smoothstep(0.0, 0.2, c) * (1.0 - smoothstep(0.65, 1.0, c))
		arm_l = arm_l.lerp(Vector3(-0.45, 0.0, -2.55), up)
		arm_r = arm_r.lerp(Vector3(-0.45, 0.0, 2.55), up)
		stretch = Vector2.ONE * 0.4 * up
		body_pos.y += sin(c * PI) * 0.16
		head_rot.x -= 0.18 * up
		held_at = HAND_CATCH + Vector3(0.0, sin(c * PI) * 0.16, 0.0)
		held_weight = up
	body_rot.x += lean
	body_rot.y += body_twist
	head_rot.x -= lean * 0.6
	head_rot.y -= body_twist * 0.9

	if _cheer > 0.0:
		_cheer -= delta
		var hop: float = absf(sin(_cheer * 9.0))
		body_pos.y += hop * 0.14
		arm_l = Vector3(-0.25, 0.0, -2.35 - hop * 0.25)
		arm_r = Vector3(-0.25, 0.0, 2.35 + hop * 0.25)
		head_rot = Vector3(-0.32, 0.0, sin(_cheer * 9.0) * 0.08)

	var rig_scale := Vector3.ONE * SIZE
	if _dash > 0.0:
		_dash -= delta
		var d: float = clampf(_dash / 0.25, 0.0, 1.0)
		rig_scale *= Vector3(1.0 - 0.18 * d, 1.0 - 0.14 * d, 1.0 + 0.34 * d)
		body_rot.x += 0.35 * d

	_rig.scale = rig_scale
	_body.position = body_pos
	_body.rotation = body_rot
	_body.scale = body_scale
	_head.position = _head_base
	_head.rotation = head_rot
	_leg_l.rotation.x = leg_l
	_leg_r.rotation.x = leg_r
	_arm_l.rotation = arm_l
	_arm_r.rotation = arm_r
	# short arms reach a little further so the throw shows past the big head
	_arm_l.scale.y = 1.0 + stretch.x
	_arm_r.scale.y = 1.0 + stretch.y
	if held_weight > 0.0 and _catch <= 0.0:
		held_at = _fist() + ITEM_OFF
	hand.position = HAND_REST.lerp(held_at, held_weight).lerp(HAND_SPRAY, _spray_blend) + shake
	hand.rotation.x = SPRAY_TILT * _spray_blend

	_apply_hit(delta)

	_blink_in -= delta
	var lid: float = 1.0
	if _blink_in < 0.12:
		lid = 0.12
	if _blink_in < 0.0:
		_blink_in = 2.0 + fposmod(_time * 1.7, 2.5)
	for e: Node3D in _eyes:
		e.scale.y = 0.12 if _hit > 0.0 else (0.35 if _cheer > 0.0 else lid)


## The right fist in this node's space, following body and arm.
func _fist() -> Vector3:
	var at: Vector3 = _body.transform * (_arm_r.transform * FIST)
	return _rig.transform * ((_body.get_parent() as Node3D).transform * at)


## Runs after the normal pose so that whatever was playing resumes by itself.
func _apply_hit(delta: float) -> void:
	var was: bool = _hit > 0.0
	if was:
		_hit = maxf(_hit - delta, 0.0)
	var down: float = 0.0
	if _hit > 0.0:
		var t: float = _hit_total - _hit
		var rise: float = minf(0.3, _hit_total * 0.35)
		down = smoothstep(0.0, minf(0.16, _hit_total * 0.2), t) * smoothstep(0.0, rise, _hit)
		_arm_l.rotation = _arm_l.rotation.lerp(Vector3(-0.4, 0.0, -1.7), down)
		_arm_r.rotation = _arm_r.rotation.lerp(Vector3(-0.4, 0.0, 1.7), down)
		_leg_l.rotation.x = lerpf(_leg_l.rotation.x, -0.5, down)
		_leg_r.rotation.x = lerpf(_leg_r.rotation.x, -0.15, down)
		_head.rotation = _head.rotation.lerp(Vector3(0.45, 0.0, sin(_time * 9.0) * 0.18), down)
	# a tilted back fall: flat enough to read as down, raised enough to stay above the floor
	_rig.rotation.x = -1.22 * down
	_rig.position = Vector3(0.0, 0.2 * down, 0.3 * down)
	if not was:
		return
	var over: bool = _hit <= 0.0
	_knife.visible = over and _action == &"chop"
	_sponge.visible = over and _action == &"wash"
	hand.visible = over
	_stars.visible = not over
	if over:
		return
	var head: Vector3 = _rig.transform * Vector3(0.0, 1.05, 0.0)
	_stars.position = head + Vector3(0.0, 0.42, 0.0)
	_stars.rotation.y = _time * 6.0


func _make_stars() -> Node3D:
	var root := Node3D.new()
	root.name = "Stars"
	var verts := PackedVector3Array([Vector3.ZERO])
	var idx := PackedInt32Array()
	for i: int in 10:
		var a: float = TAU * i / 10.0
		var r: float = 0.11 if i % 2 == 0 else 0.047
		verts.append(Vector3(sin(a) * r, cos(a) * r, 0.0))
		idx.append_array([0, 1 + i, 1 + (i + 1) % 10])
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
	m.albedo_color = Color("#ffd21e")
	for i: int in 3:
		var star := MeshInstance3D.new()
		star.mesh = mesh
		star.material_override = m
		star.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var a: float = TAU * i / 3.0
		star.position = Vector3(sin(a) * 0.36, 0.0, cos(a) * 0.36)
		root.add_child(star)
	return root
