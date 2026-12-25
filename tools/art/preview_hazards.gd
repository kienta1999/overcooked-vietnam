extends Node3D
## Sheet of the obstacle models and the knocked-over pose:
## godot ... res://tools/art/preview_hazards.tscn -- <out.png>


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var out: String = args[0] if args.size() > 0 else "user://hazards.png"
	var we := WorldEnvironment.new()
	we.environment = EnvironmentVisuals.make_environment(Color("#cbb89c"), Color("#dfe6f2"), 0.55)
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -30, 0)
	sun.shadow_enabled = true
	add_child(sun)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(40, 30)
	ground.mesh = plane
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color("#b9a68c")
	ground.material_override = paint
	ground.position.y = -0.02
	add_child(ground)
	var train: Node3D = _add(Visuals.hazard(&"train"), Vector3(0, 0, -3.4), 62.0)
	train.name = "Train"
	for i: int in 4:
		_add(Visuals.hazard(&"scooter", i), Vector3(-3.75 + i * 2.5, 0, 0.1), 50.0)
	var boat: Node3D = _add(Visuals.hazard(&"boat"), Vector3(-4.2, 0, 3.0), 75.0)
	var plate: Node3D = Visuals.dish("plate", ["com_ga"] as Array[String], false)
	boat.add_child(plate)
	plate.position = (boat.get_node("Top") as Marker3D).position
	_add(ArtLib.model("hazards/bridge"), Vector3(-1.2, 0.03, 3.0), 0.0)
	_add(ArtLib.model("hazards/mooring"), Vector3(0.9, 0, 3.0), 0.0)
	_add(ArtLib.model("hazards/signal"), Vector3(1.6, 0, 3.0), 0.0)
	_add(ArtLib.model("hazards/barrier"), Vector3(2.4, 0, 3.0), -90.0)
	var cook: CharacterVisual = Visuals.character(0)
	_add(cook, Vector3(4.9, 0, 3.2), 70.0)
	cook.play_hit(1.0)
	cook.set_process(false)
	for f: int in 30:
		cook.advance(1.0 / 60.0)
	var cam := Camera3D.new()
	cam.fov = 32.0
	cam.rotation_degrees.x = -40.0
	cam.position = Vector3(0, 11.3, 13.6)
	add_child(cam)
	for f: int in 30:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out)
	get_tree().quit()


func _add(n: Node3D, at: Vector3, yaw: float) -> Node3D:
	add_child(n)
	n.position = at
	n.rotation_degrees.y = yaw
	return n
