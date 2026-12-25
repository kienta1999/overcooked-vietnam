extends Node3D
## Level preview:
## godot ... res://tools/art/preview_level.tscn -- <level_id> <out.png> [leak|blackout|close]

const POSES: Array[String] = ["carry", "chop", "run", "cheer"]


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var id: String = args[0] if args.size() > 0 else "pho_sang"
	var out: String = args[1] if args.size() > 1 else "user://level.png"
	var mode: String = args[2] if args.size() > 2 else ""
	var level := LevelConfig.load_level(id)
	var env: Node3D = Visuals.environment(level)
	add_child(env)
	var spawns: Dictionary = {}
	var size: Vector2i = level.size()
	for row: int in size.y:
		for col: int in size.x:
			var code: String = level.layout[row][col]
			var at: Vector3 = level.tile_position(col, row)
			if code in "1234":
				spawns[int(code) - 1] = at
			if code in ".~1234":
				continue
			var st: Node3D = Visuals.station(code)
			add_child(st)
			st.position = at
			# front toward the walkable floor
			if col == 0 and row > 0 and row < size.y - 1:
				st.rotation.y = PI / 2
			elif col == size.x - 1 and row > 0 and row < size.y - 1:
				st.rotation.y = -PI / 2
			elif row == size.y - 1:
				st.rotation.y = PI
			if st.has_method(&"set_active") and code in "PGKWFH":
				st.call(&"set_active", true)
			if code == "T" and (row + col) % 4 == 0:
				var held: Node3D = Visuals.item("rau:whole:raw")
				st.add_child(held)
				held.position = (st.get_node("Top") as Marker3D).position
	for i: int in 4:
		var c: CharacterVisual = Visuals.character(i)
		add_child(c)
		c.position = spawns.get(i, Vector3(i - 1.5, 0, 0))
		c.rotation.y = [0.2, -PI / 2.6, PI / 2.4, -0.25][i]
		match POSES[i]:
			"carry":
				c.set_carrying(true)
				var dish: Node3D = Visuals.dish("bowl", ["nuoc_pho"] as Array[String], false)
				c.hand.add_child(dish)
			"run":
				c.set_motion(1.0)
			"chop":
				c.set_action(&"chop")
			"cheer":
				c.cheer()
		c.set_process(false)
		for f: int in 22:
			c.advance(1.0 / 60.0)
	if mode in ["leak", "blackout"]:
		env.call(&"set_event", StringName(mode), true)
	var cam := Camera3D.new()
	add_child(cam)
	EnvironmentVisuals.frame_camera(cam, level)
	if mode == "close":
		cam.position = cam.position.lerp(Vector3(0, 0.5, 0), 0.55)
	Visuals.fx(&"steam", self, Vector3(0, 1.1, 0.0))
	for f: int in 45:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out)
	var unique: int = 0
	for mi: MeshInstance3D in ArtLib.meshes(self):
		if mi.is_visible_in_tree():
			for k: int in mi.mesh.get_surface_count():
				@warning_ignore("integer_division")
				unique += (mi.mesh.surface_get_arrays(k)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
	print("LEVEL %s unique_tris=%d" % [id, unique])
	print("LEVEL %s draw_calls=%d primitives=%d objects=%d" % [id,
		int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)),
		int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME))])
	get_tree().quit()
