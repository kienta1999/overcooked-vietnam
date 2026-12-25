extends SceneTree
## Calls every world-art entry point: godot --headless --path . -s res://tools/art/smoke.gd


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var holder := Node3D.new()
	root.add_child(holder)
	for code: String in "TCPGFHKRBDLVUWXabhngcmpdrtosi#":
		var s: Node3D = StationVisuals.make(code)
		holder.add_child(s)
		assert(s.get_node_or_null("Top") != null, "no Top on %s" % code)
		s.call(&"set_active", true)
		s.call(&"set_active", false)
		s.call(&"set_active", true)
	var chars: Array[CharacterVisual] = []
	for i: int in 4:
		var c := CharacterVisual.new(i)
		holder.add_child(c)
		chars.append(c)
	for a: StringName in [&"chop", &"wash", &"roll", &""]:
		for c: CharacterVisual in chars:
			c.set_action(a)
			c.set_motion(0.8)
			c.set_carrying(a == &"")
			c.play_dash()
			c.cheer()
		await process_frame
	for id: String in LevelConfig.all_ids():
		var env: Node3D = EnvironmentVisuals.make(LevelConfig.load_level(id))
		holder.add_child(env)
		for e: StringName in [&"leak", &"blackout"]:
			env.call(&"set_event", e, true)
			await process_frame
			env.call(&"set_event", e, false)
		env.free()
	for f: StringName in [&"chop", &"steam", &"smoke", &"splash", &"dash", &"coins", &"poof"]:
		for n: int in 9:
			FxVisuals.play(f, holder, Vector3(n * 0.1, 1.0, 0.0))
	await process_frame
	print("SMOKE OK")
	quit()
