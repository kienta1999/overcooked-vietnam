extends Node3D
## The boss level staged without its rules:
## godot ... res://tools/art/preview_ogre.tscn -- <out_dir> [shot,shot,...]
## Writes ogre_<shot>.png per shot (all of them without a list). "close" suffixed shots look at the
## ogre from nearer.

const SHOTS: Array[String] = ["idle", "course1", "course2", "hungry", "fed", "slam_warn", "slam_hit",
	"breath_warn", "breath", "call", "roar", "angry", "eat", "full", "lost", "blackout", "leak", "train",
	"idle_close", "roar_close", "full_close"]
const STEP: float = 1.0 / 30.0

var _level: LevelConfig
var _env: Node3D
var _ogre: OgreVisual
var _camera: KitchenCamera
var _cooks: Array[CharacterVisual] = []
var _extra: Array[Node] = []
var _spots: Array[Vector3] = []


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var out: String = args[0] if args.size() > 0 else "user://"
	var wanted: PackedStringArray = args[1].split(",") if args.size() > 1 else PackedStringArray(SHOTS)
	RenderingServer.render_loop_enabled = false
	_level = LevelConfig.load_level("chan_tinh")
	_build()
	for shot: String in wanted:
		await _take(shot)
		# the game's shake is not wanted in a still
		_camera.h_offset = 0.0
		_camera.v_offset = 0.0
		RenderingServer.render_loop_enabled = true
		for f: int in 4:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(out.path_join("ogre_%s.png" % shot))
		print("SHOT %s draw_calls=%d" % [shot,
			int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))])
		RenderingServer.render_loop_enabled = false
	get_tree().quit()


func _build() -> void:
	_env = Visuals.environment(_level)
	add_child(_env)
	var size: Vector2i = _level.size()
	var heaters: Array[Vector3] = []
	for row: int in size.y:
		for col: int in size.x:
			var code: String = _level.layout[row][col]
			var at: Vector3 = _level.tile_position(col, row)
			if code in "1234":
				_spots.append(at)
			if code in ".~1234=-":
				continue
			var st: Node3D = Visuals.station(code)
			add_child(st)
			st.position = at
			if col == 0 and row > 0 and row < size.y - 1:
				st.rotation.y = PI / 2
			elif col == size.x - 1 and row > 0 and row < size.y - 1:
				st.rotation.y = -PI / 2
			elif row == size.y - 1:
				st.rotation.y = PI
			if st.has_method(&"set_active") and code in "PGKWFH":
				st.call(&"set_active", true)
			if code in "PG":
				heaters.append(at)
			if code == "T" and (row + col) % 3 == 0:
				var parts: Array[String] = ["nuoc_pho"]
				if col % 2 == 0:
					parts = ["suon:whole:cooked"]
				var dish: Node3D = Visuals.dish("plate" if col % 2 == 0 else "bowl", parts, false)
				st.add_child(dish)
				dish.position = (st.get_node("Top") as Marker3D).position
	for i: int in 4:
		var cook: CharacterVisual = Visuals.character(i)
		add_child(cook)
		cook.position = _spots[i % _spots.size()]
		cook.rotation.y = [0.3, -0.9, 0.8, -0.3][i]
		_cooks.append(cook)
	_cooks[0].position = Vector3(2.5, 0, -1.5)
	_cooks[0].set_carrying(true)
	_cooks[0].hand.add_child(Visuals.dish("bowl", ["nuoc_pho"] as Array[String], false))
	_ogre = Visuals.ogre() as OgreVisual
	add_child(_ogre)
	_ogre.position = _level.boss_seat()
	_ogre.set_process(false)
	_camera = KitchenCamera.new()
	_camera.setup(size, _level.boss_seat())
	add_child(_camera)


func _take(shot: String) -> void:
	for n: Node in _extra:
		if is_instance_valid(n):
			n.free()
	_extra.clear()
	_env.call(&"set_event", &"blackout", false)
	_env.call(&"set_event", &"leak", false)
	_env.call(&"set_hazard", &"idle", 1)
	# the lights fade back up over real frames
	await get_tree().create_timer(0.4).timeout
	# a fresh ogre, since the two endings are never left
	if is_instance_valid(_ogre):
		_ogre.free()
	_ogre = Visuals.ogre() as OgreVisual
	add_child(_ogre)
	_ogre.position = _level.boss_seat()
	_ogre.set_process(false)
	_camera.frame()
	var close: bool = shot.ends_with("_close")
	var base: String = shot.trim_suffix("_close")
	_ogre.set_hunger(0.35)
	match base:
		"idle":
			_run(1.0)
		"course1", "course2":
			_ogre.set_course(int(base.right(1)))
			_run(1.5)
		"hungry":
			_ogre.set_hunger(1.0)
			_run(2.0)
		"fed":
			_ogre.set_hunger(0.0)
			_ogre.set_course(2)
			_run(2.0)
		"slam_warn", "slam_hit":
			var marks: Array[Node3D] = []
			var fists: Array[OgreFist] = []
			for i: int in [1, 3]:
				var mark: Node3D = Visuals.danger_mark(&"slam", 1.1)
				_add(mark, _cooks[i].position)
				marks.append(mark)
				var fist := Visuals.ogre_fist() as OgreFist
				_add(fist, _cooks[i].position)
				fist.set_process(false)
				fist.strike(2.0)
				fists.append(fist)
			_ogre.play(&"slam", 2.0)
			var until: float = 1.4 if base == "slam_warn" else 2.1
			var t: float = 0.0
			while t < until - 0.001:
				_run(STEP)
				t += STEP
				for i: int in 2:
					if is_instance_valid(fists[i]):
						fists[i].advance(STEP)
					marks[i].call(&"set_progress", t / 2.0)
			if base == "slam_hit":
				for m: Node3D in marks:
					m.visible = false
		"breath_warn", "breath":
			var at: Array[Vector3] = [_level.tile_position(0, 3), _level.tile_position(12, 7)]
			for p: Vector3 in at:
				var mark: Node3D = Visuals.danger_mark(&"breath", 0.5)
				_add(mark, p)
				mark.call(&"set_progress", 0.6 if base == "breath_warn" else 1.0)
			_ogre.play(&"breath", 2.5)
			_run(1.9 if base == "breath_warn" else 2.52)
		"call":
			_ogre.play(&"call", 2.0)
			_run(1.0)
		"roar":
			_ogre.set_course(1)
			_ogre.play(&"roar", 1.6)
			_run(0.6)
		"angry":
			_ogre.play(&"angry", 2.5)
			_run(1.13)
		"eat":
			_ogre.play(&"eat", 0.6)
			_run(0.1)
		"full":
			_ogre.set_hunger(0.0)
			_ogre.play(&"full", 2.5)
			_run(3.4 if close else 0.9)
		"lost":
			_ogre.set_hunger(1.0)
			_ogre.set_course(2)
			_ogre.play(&"lost", 2.5)
			_run(1.22)
		"blackout":
			_env.call(&"set_event", &"blackout", true)
			_run(1.0)
			await get_tree().create_timer(0.6).timeout
		"leak":
			_env.call(&"set_event", &"leak", true)
			_ogre.play(&"call", 2.0)
			_run(0.8)
			await get_tree().create_timer(0.6).timeout
		"train":
			_env.call(&"set_hazard", &"warning", 1)
			_ogre.play(&"call", 2.0)
			_run(0.8)
	if close:
		var target: Vector3 = _level.boss_seat() + Vector3(0, 1.7, 0)
		_camera.position = target + (_camera.position - target).normalized() * 9.0
		_camera.position += _camera.basis.y * 0.0
		_camera.rotation_degrees = Vector3(-KitchenCamera.PITCH_DEG, 0, 0)
		_camera.position = target + _camera.basis.z * 9.5


func _add(node: Node3D, at: Vector3) -> void:
	add_child(node)
	node.position = at
	_extra.append(node)


func _run(seconds: float) -> void:
	var left: float = seconds
	while left > 0.001:
		var step: float = minf(left, STEP)
		_ogre.advance(step)
		for c: CharacterVisual in _cooks:
			c.advance(step)
		left -= step
