extends Node3D
## Character close-ups: godot ... res://tools/art/preview_chars.tscn -- out.png [mode]
## Modes: all (default) the eight looks from the front and behind; lobby them as large as a
## lobby card shows them; seats every look in every seat's shirt; game them at the size and angle
## of the kitchen camera; poses <look> one look holding, throwing, catching and spraying; hit all
## eight knocked over.

const SEAT_NAMES: Array[String] = ["red", "blue", "yellow", "green"]

var _cam: Camera3D


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var out: String = args[0] if args.size() > 0 else "user://chars.png"
	var mode: String = args[1] if args.size() > 1 else "all"
	_stage()
	match mode:
		"lobby":
			_lobby()
		"seats":
			_seats()
		"game":
			_game()
		"hit":
			_hit()
		"poses":
			_poses(args[2].to_int() if args.size() > 2 else 0)
		_:
			_all()
	for f: int in 6:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out)
	print("saved ", out)
	get_tree().quit()


func _stage() -> void:
	var env := WorldEnvironment.new()
	env.environment = EnvironmentVisuals.make_environment(Color("#e9d9c0"), Color("#fff0dc"), 0.55)
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 28, 0)
	sun.light_color = Color("#fff1d8")
	sun.light_energy = 1.15
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 40.0
	add_child(sun)
	var floor_mesh := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(60, 60)
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color("#c9a27a")
	pm.material = fm
	floor_mesh.mesh = pm
	add_child(floor_mesh)
	_cam = Camera3D.new()
	add_child(_cam)


func _view(from: Vector3, at: Vector3, fov: float) -> void:
	_cam.fov = fov
	_cam.position = from
	_cam.look_at(at)


## A cook frozen after `ticks` of animation.
func _cook(look: int, seat: int, at: Vector3, yaw: float, ticks: int = 20, setup: Callable = Callable()) -> CharacterVisual:
	var c: CharacterVisual = Visuals.character(look, seat)
	add_child(c)
	c.set_process(false)
	c.position = at
	c.rotation.y = yaw
	c._time = 0.0
	c._blink_in = 9.0
	if setup.is_valid():
		setup.call(c)
	for f: int in ticks:
		c.advance(1.0 / 60.0)
	return c


func _all() -> void:
	for i: int in CharacterVisual.LOOKS:
		var x: float = (i % 4) * 1.2 - 1.8
		_cook(i, -1, Vector3(x, 0, 0.9 if i >= 4 else -0.9), 0.25 if i % 2 == 0 else -0.25)
	for i: int in CharacterVisual.LOOKS:
		_cook(i, -1, Vector3(i * 0.9 - 3.15, 0, -3.3), PI * 0.8)
	_view(Vector3(0, 4.4, 7.4), Vector3(0, 0.55, -0.8), 34)


func _lobby() -> void:
	for i: int in CharacterVisual.LOOKS:
		@warning_ignore("integer_division")
		var row: int = i / 4
		_cook(i, -1, Vector3((i % 4) * 1.25 - 1.875, 0, row * 1.9 - 1.0), 0.3 if i % 2 == 0 else -0.3)
	_view(Vector3(0, 3.0, 8.6), Vector3(0, 0.75, 0), 30)


func _seats() -> void:
	for seat: int in 4:
		for i: int in CharacterVisual.LOOKS:
			_cook(i, seat, Vector3(i * 1.1 - 3.85, 0, seat * 1.75 - 2.6), 0.0)
	_view(Vector3(0, 13.0, 11.0), Vector3(0, 0.6, -0.1), 30)


func _game() -> void:
	# about the distance of KitchenCamera on a middle sized level: pitch 55, FOV 32
	for i: int in CharacterVisual.LOOKS:
		@warning_ignore("integer_division")
		var row: int = i / 4
		var at := Vector3((i % 4) * 2.0 - 3.0, 0, row * 2.2 - 1.4)
		_cook(i, i % 4, at, 0.0)
		_cook(i, i % 4, at + Vector3(8.0, 0, 0), 1.6 if i % 2 == 0 else -2.4)
	var back := Vector3(0.0, sin(deg_to_rad(55.0)), cos(deg_to_rad(55.0)))
	_view(Vector3(4.0, 0.6, 0) + back * 22.0, Vector3(4.0, 0.6, 0), 32)


func _hit() -> void:
	for i: int in CharacterVisual.LOOKS:
		@warning_ignore("integer_division")
		var row: int = i / 4
		_cook(i, -1, Vector3((i % 4) * 2.0 - 3.0, 0, row * 2.2 - 1.0), 1.3 if row == 0 else 0.0, 40,
			func(v: CharacterVisual) -> void: v.play_hit(3.0))
	_view(Vector3(0, 6.5, 6.5), Vector3(0, 0.3, 0), 36)


func _poses(look: int) -> void:
	var yaws: Array[float] = [0.0, 0.9, -1.5]
	for row: int in 3:
		var z: float = row * 1.9 - 1.9
		var yaw: float = yaws[row]
		var c: CharacterVisual = _cook(look, -1, Vector3(-3.0, 0, z), yaw, 30,
			func(v: CharacterVisual) -> void: v.set_carrying(true))
		c.hand.add_child(Visuals.dish("bowl", ["banh_pho:whole:cooked", "thit_bo:chopped:raw", "hanh:chopped:raw", "nuoc_pho"], false))
		c = _cook(look, -1, Vector3(-1.5, 0, z), yaw, 30,
			func(v: CharacterVisual) -> void:
				v.set_carrying(true)
				v.set_aiming(true))
		c.hand.add_child(Visuals.item("banh_mi:whole:cooked"))
		c = _cook(look, -1, Vector3(0.0, 0, z), yaw, 8,
			func(v: CharacterVisual) -> void:
				v.set_carrying(true)
				v.play_catch())
		c.hand.add_child(Visuals.item("banh_mi:whole:cooked"))
		c = _cook(look, -1, Vector3(1.5, 0, z), yaw, 30,
			func(v: CharacterVisual) -> void:
				v.set_carrying(true)
				v.set_action(&"spray"))
		c.hand.add_child(Visuals.extinguisher())
		_cook(look, -1, Vector3(3.0, 0, z), yaw, 11,
			func(v: CharacterVisual) -> void: v.set_action(&"chop"))
	_view(Vector3(0, 6.0, 7.4), Vector3(0, 0.75, -0.2), 34)
