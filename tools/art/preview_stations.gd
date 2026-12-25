extends Node3D
## Station sheet from the gameplay camera angle (pitch 55, a tile about 120 px at 1080p).
## gd_render --resolution 1920x1080 res://tools/art/preview_stations.tscn -- <mode> <out.png>
## modes: new (idle and active), held, old, crates (all 27), vessels (stacks next to the held one), tables

const NEW: String = "SEAJYNQOIZ"
const OLD: String = "PGFHKCRXWV"
## by group: cold, vegetables, bean sprouts, dry
const CRATE_CODES: String = "bcgowylkeijhrdu5anz6mtfxqsp"
const VESSELS: Dictionary = {"B": "bowl", "D": "plate", "L": "cup"}
## station code -> items tried on it
const HELD: Array = [
	["S", "tom:whole:cooked"], ["S", "banh_mi:whole:cooked"], ["S", "bot_xeo:whole:cooked"],
	["S", "trung:whole:cooked"], ["S", "thit_bam:whole:raw"], ["E", "bot_gao:whole:raw"], ["E", "tom:whole:raw"],
	["E", "banh_mi:whole:raw"], ["A", "trung:whole:raw"], ["A", "trung:chopped:raw"],
	["P", "tom:whole:raw"], ["P", "banh_pho:whole:raw"], ["P", "gio_heo:whole:cooked"], ["P", "ga:whole:raw"],
	["G", "banh_mi:whole:cooked"], ["G", "gio_heo:whole:raw"], ["G", "suon:whole:raw"], ["G", "tom:whole:cooked"],
]


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var mode: String = args[0] if args.size() > 0 else "new"
	var out: String = args[1] if args.size() > 1 else "/tmp/xv_stations/sheet.png"
	var cells: Array[Node3D] = []
	var cols: int = 10
	match mode:
		"new", "old":
			var codes: String = NEW if mode == "new" else OLD
			for active: bool in [false, true]:
				for c: String in codes:
					var s: Node3D = Visuals.station(c)
					if active:
						s.call(&"set_active", true)
					cells.append(s)
		"held":
			cols = 6
			for pair: Array in HELD:
				var s: Node3D = Visuals.station(pair[0])
				s.call(&"set_active", true)
				var item: Node3D = Visuals.item(pair[1])
				(s.get_node("Top") as Node3D).add_child(item)
				cells.append(s)
		"crates":
			cols = 9
			for c: String in CRATE_CODES:
				cells.append(Visuals.station(c))
		"vessels":
			cols = 6
			for c: String in VESSELS:
				cells.append(Visuals.station(c))
				var table: Node3D = StationVisuals.make("T", -1)
				(table.get_node("Top") as Node3D).add_child(Visuals.dish(VESSELS[c], [] as Array[String], false))
				cells.append(table)
			for c: String in VESSELS:
				var table: Node3D = StationVisuals.make("T", -1)
				(table.get_node("Top") as Node3D).add_child(Visuals.dish(VESSELS[c], [] as Array[String], true))
				cells.append(table)
		"tables":
			cols = 5
			for k: int in 3:
				for v: int in [-1, 0, 1, 2, 3]:
					var s: Node3D = StationVisuals.make("T", v)
					var thing: Node3D = null
					if k == 1:
						thing = Visuals.dish("plate", ["goi_cuon"] as Array[String], false)
					elif k == 2:
						thing = Visuals.dish("bowl", ["nuoc_pho"] as Array[String], false)
					if thing != null:
						(s.get_node("Top") as Node3D).add_child(thing)
					cells.append(s)
	var step := Vector2(1.18, 1.55)
	var rows: int = ceili(cells.size() / float(cols))
	for i: int in cells.size():
		add_child(cells[i])
		@warning_ignore("integer_division")
		cells[i].position = Vector3((i % cols - (cols - 1) / 2.0) * step.x, 0, (i / cols - (rows - 1) / 2.0) * step.y)
	_stage()
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = 16.0
	# frame 14 tiles across, the widest level: a tile is about 130 px
	var width: float = maxf(cols * step.x + 0.4, 9.0 if mode != "new" and mode != "old" else 13.0)
	var dist: float = width / (16.0 / 9.0) / (2.0 * tan(deg_to_rad(cam.fov / 2.0)))
	var dir := Vector3(0, sin(deg_to_rad(55)), cos(deg_to_rad(55)))
	cam.position = Vector3(0, 0.9, 0.1) + dir * dist
	cam.look_at(Vector3(0, 0.9, 0.1))
	for f: int in 70:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out)
	print("saved ", out, " draws=", int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
	get_tree().quit()


func _stage() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("6d5a4c")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("fff0dd")
	env.ambient_light_energy = 0.45
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.ssao_enabled = true
	env.ssao_radius = 0.2
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, -35, 0)
	sun.light_energy = 0.95
	sun.light_color = Color("fff3e0")
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 60.0
	add_child(sun)
	var floor_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(60, 40)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("b59a82")
	mat.roughness = 0.85
	plane.material = mat
	floor_mesh.mesh = plane
	add_child(floor_mesh)
