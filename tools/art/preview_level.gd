extends Node3D
## Level preview:
## godot ... res://tools/art/preview_level.tscn -- <level_id> <out.png> [leak|blackout|close]
## Levels with an obstacle also take idle|warning|active|hit, optionally followed by +blackout.

## Draft layouts of docs/PLAN_VAT_CAN.md, used while the level file has no lane yet.
const DRAFTS: Dictionary = {
	"ha_noi": ["#nwryf==cCCsX#", "P.....==.....R", "G.1..T==T..2.R", "E....T==T....N", "S....T==T....V",
			"E.3..T==T..4.V", "W.....==.....T", "#TUBDL==KKAqT#"],
	"hoi_an": ["#kdrC---xo5X#", "P....---....S", "P.1..---..2.S", "Y....---....S", "P.3..---..4.V",
			"W...........V", "#TUDD---DDTT#"],
	"sai_gon": ["#6oyhTCCTedqX#", "P............G", "P.1..TTTT..2.S", "O............J", "==============",
			"G.3..TTTT..4.V", "W............V", "#TUBBDDLKKsiT#"],
}

const POSES: Array[String] = ["carry", "chop", "run", "cheer"]

var _cooks: Array[CharacterVisual] = []


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var id: String = args[0] if args.size() > 0 else "pho_sang"
	var out: String = args[1] if args.size() > 1 else "user://level.png"
	var mode: String = args[2] if args.size() > 2 else ""
	var level := LevelConfig.load_level(id)
	if DRAFTS.has(id) and not ("".join(level.layout).contains("=") or "".join(level.layout).contains("-")):
		level.layout = PackedStringArray(DRAFTS[id] as Array)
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
			if code in ".~1234=-":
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
		_cooks.append(c)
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
	var parts: PackedStringArray = mode.split("+")
	if parts[0] == "hit":
		# one cook flat on the floor in the lane, one getting up
		for i: int in 2:
			var victim: CharacterVisual = _cooks[i + 1]
			victim.position = Vector3([-2.6, 2.8][i], 0, 1.8) if id == "ha_noi" else Vector3([-3.6, 1.4][i], 0, 1.2)
			victim.play_hit(1.0)
			for f: int in [30, 50][i]:
				victim.advance(1.0 / 60.0)
	for m: String in parts:
		if m in ["leak", "blackout"]:
			env.call(&"set_event", StringName(m), true)
	if DRAFTS.has(id):
		_obstacle(id, env, level, parts[0])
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
	var surroundings: int = 0
	for mi: MeshInstance3D in ArtLib.meshes(env):
		for k: int in mi.mesh.get_surface_count():
			@warning_ignore("integer_division")
			surroundings += (mi.mesh.surface_get_arrays(k)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
	print("LEVEL %s unique_tris=%d environment_tris=%d" % [id, unique, surroundings])
	print("LEVEL %s draw_calls=%d primitives=%d objects=%d" % [id,
		int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)),
		int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME))])
	get_tree().quit()


## Puts the level's obstacle where a player would see it in the given state.
func _obstacle(id: String, env: Node3D, level: LevelConfig, state: String) -> void:
	if id == "hoi_an":
		# one boat docked at each bank, or both under way
		var rows: Array = [2, 4]
		for i: int in 2:
			var boat: Node3D = Visuals.hazard(&"boat")
			add_child(boat)
			var x: float = [-1.0, 1.0][i] if state != "active" else [0.15, -0.3][i]
			boat.position = level.tile_position(6, rows[i]) + Vector3(x, 0, 0)
			boat.rotation.y = PI / 2 if i == 0 else -PI / 2
			if i == 0 or state == "active":
				var plate: Node3D = Visuals.dish("plate", ["com_ga"] as Array[String], false)
				boat.add_child(plate)
				plate.position = (boat.get_node("Top") as Marker3D).position
		return
	if state == "idle" or state == "" or state == "hit" and id == "ha_noi":
		return
	env.call(&"set_hazard", &"warning" if state == "warning" else &"active", 1)
	if state == "warning":
		return
	if id == "ha_noi":
		var train: Node3D = Visuals.hazard(&"train")
		add_child(train)
		train.position = Vector3(0, 0, -0.6)
		return
	var lane: Vector2 = HazardVisuals.lanes(level).street
	for i: int in 2:
		var scooter: Node3D = Visuals.hazard(&"scooter", i + (2 if state == "hit" else 0))
		add_child(scooter)
		scooter.position = Vector3([-1.6, 3.4][i], 0, (lane.x + lane.y) * 0.5)
		scooter.rotation.y = PI / 2
