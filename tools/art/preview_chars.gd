extends Node3D
## Character close-up: godot ... res://tools/art/preview_chars.tscn -- out.png [mode]


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var out: String = args[0] if args.size() > 0 else "user://chars.png"
	var env := WorldEnvironment.new()
	env.environment = EnvironmentVisuals.make_environment(Color("#e9d9c0"), Color("#fff0dc"), 0.55)
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 28, 0)
	sun.light_color = Color("#fff1d8")
	sun.light_energy = 1.15
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 30.0
	add_child(sun)
	var floor_mesh := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(30, 30)
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color("#c9a27a")
	pm.material = fm
	floor_mesh.mesh = pm
	add_child(floor_mesh)
	var poses: Array[String] = ["idle", "run", "carry", "chop", "idle", "wash", "cheer", "dash"]
	for i: int in 8:
		var c: CharacterVisual = Visuals.character(i % 4)
		add_child(c)
		@warning_ignore("integer_division")
		c.position = Vector3((i % 4) * 1.15 - 1.72, 0, -1.5 if i >= 4 else 0.35)
		c.rotation.y = [0.3, 0.6, -0.5, -0.3][i % 4] if i >= 4 else 0.0
		var p: String = poses[i] if i >= 4 else "idle"
		match p:
			"run":
				c.set_motion(1.0)
			"carry":
				c.set_carrying(true)
			"chop", "wash":
				c.set_action(StringName(p))
			"cheer":
				c.cheer()
			"dash":
				c.play_dash()
		c.set_process(false)
		for f: int in 20:
			c.advance(1.0 / 60.0 if p != "dash" else 1.0 / 400.0)
	var cam := Camera3D.new()
	cam.fov = 32
	add_child(cam)
	cam.position = Vector3(0, 4.0, 6.2)
	cam.look_at(Vector3(0, 0.6, -0.45))
	for f: int in 6:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out)
	print("saved ", out)
	get_tree().quit()
