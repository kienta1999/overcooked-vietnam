extends GutTest
## Chằn Tinh: the interface the rules call, acts that end, the fist on time, a small draw budget.

const DT: float = 1.0 / 60.0
const DRAW_BUDGET: int = 40
const SOUNDS: Array[String] = [
	"ogre_roar_0", "ogre_growl_0", "ogre_eat_0", "ogre_angry_0", "slam_0", "ogre_breath_0", "ogre_full_0",
	"ogre_sad_0",
]


func _ogre() -> OgreVisual:
	var o: OgreVisual = Visuals.ogre() as OgreVisual
	add_child_autofree(o)
	o.set_process(false)
	return o


func _run(node: Node3D, seconds: float) -> void:
	for i: int in ceili(seconds / DT):
		node.call(&"advance", DT)


## Surfaces drawn by what is visible under `root`, a second time for those that cast a shadow.
func _draws(root: Node) -> int:
	var total: int = 0
	for found: Node in root.find_children("*", "GeometryInstance3D", true, false):
		var g: GeometryInstance3D = found as GeometryInstance3D
		if not g.is_visible_in_tree():
			continue
		var surfaces: int = 1
		if g is MeshInstance3D:
			surfaces = (g as MeshInstance3D).mesh.get_surface_count()
		var casts: bool = g.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		total += surfaces * (2 if casts and not g is Label3D else 1)
	return total


func test_the_interface() -> void:
	var o: OgreVisual = _ogre()
	for method: StringName in [&"set_course", &"set_hunger", &"play", &"mouth"]:
		assert_true(o.has_method(method), "ogre.%s" % method)
	for i: int in 3:
		o.set_course(i)
		o.set_hunger(i / 2.0)
		_run(o, 0.2)
	var mouth: Vector3 = o.mouth()
	assert_between(mouth.y, 0.8, 3.2, "the mouth is over the counters")
	assert_gt(mouth.z, o.global_position.z, "the mouth is in front, towards the kitchen")


func test_acts_end_by_themselves() -> void:
	for act: StringName in OgreVisual.ACTS:
		var o: OgreVisual = _ogre()
		o.play(act, 1.0)
		assert_eq(o.current_act(), act)
		_run(o, 2.5)
		assert_eq(o.current_act(), act if act in OgreVisual.ENDINGS else &"", "%s" % act)


func test_a_snack_does_not_cut_off_a_warning() -> void:
	var o: OgreVisual = _ogre()
	o.play(&"slam", 1.5)
	o.play(&"eat", 0.6)
	assert_eq(o.current_act(), &"slam")


func test_the_fist_lands_at_the_end_of_the_warning() -> void:
	var fist: OgreFist = Visuals.ogre_fist() as OgreFist
	add_child_autofree(fist)
	fist.set_process(false)
	watch_signals(fist)
	fist.strike(1.2)
	_run(fist, 1.1)
	assert_gt(fist.height(), 0.1, "still coming down")
	assert_signal_not_emitted(fist, "landed")
	_run(fist, 0.15)
	assert_eq(fist.height(), 0.0)
	assert_signal_emit_count(fist, "landed", 1)
	assert_false(fist.is_queued_for_deletion(), "it stays for a moment")
	_run(fist, 0.75)
	assert_true(fist.is_queued_for_deletion(), "and frees itself")


func test_the_marks() -> void:
	for kind: StringName in [&"slam", &"breath"]:
		var mark: DangerMark = Visuals.danger_mark(kind, 1.1) as DangerMark
		add_child_autofree(mark)
		assert_true(mark.has_method(&"set_progress"))
		mark.set_progress(0.5)
		mark.set_progress(2.0)
		assert_gt(mark.find_children("*", "MeshInstance3D", true, false).size(), 0, "%s" % kind)


func test_draw_budget() -> void:
	var o: OgreVisual = _ogre()
	assert_lte(_draws(o), DRAW_BUDGET, "at rest")
	var mark: Node3D = Visuals.danger_mark(&"breath", 0.6)
	add_child_autofree(mark)
	mark.position = Vector3(0.0, 0.9, 5.0)
	o.play(&"breath", 1.0)
	_run(o, 1.0)
	assert_lte(_draws(o), DRAW_BUDGET, "while breathing fire")


func test_shaking_only_moves_the_picture() -> void:
	var camera: KitchenCamera = KitchenCamera.new()
	camera.setup(Vector2i(16, 8), Vector3(4.0, 0.0, -5.7))
	add_child_autofree(camera)
	var before: Transform3D = camera.global_transform
	camera.shake()
	camera._process(0.05)
	assert_eq(camera.global_transform, before)
	assert_gt(absf(camera.h_offset) + absf(camera.v_offset), 0.0)
	camera._process(1.0)
	assert_eq(camera.h_offset, 0.0)
	assert_eq(camera.v_offset, 0.0)


func test_sounds_and_music() -> void:
	for sound: String in SOUNDS:
		assert_true(ResourceLoader.exists("res://assets/audio/sfx/%s.wav" % sound), sound)
	assert_true(ResourceLoader.exists("res://assets/audio/music/boss.ogg"), "boss music")
	assert_eq(Game.music_for("chan_tinh"), &"boss")


func test_the_fist_has_the_skin_of_the_course() -> void:
	var fist: OgreFist = Visuals.ogre_fist() as OgreFist
	add_child_autofree(fist)
	for i: int in 3:
		fist.set_course(i)
		assert_eq(fist._mat.get_shader_parameter(&"flush_amount"), OgreVisual.FLUSH[i])
