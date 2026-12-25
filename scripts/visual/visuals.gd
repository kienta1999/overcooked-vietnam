class_name Visuals extends RefCounted
## STUB - owner: ART. Coloured boxes so other modules can run.
static func _box(s: Vector3, c: Color) -> Node3D:
	var n := Node3D.new()
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = s
	var mat := StandardMaterial3D.new()
	mat.albedo_color = c
	b.material = mat
	m.mesh = b
	m.position.y = s.y / 2.0
	n.add_child(m)
	return n
static func item(key: String) -> Node3D:
	return _box(Vector3.ONE * 0.3, Color.from_hsv((key.hash() % 100) / 100.0, 0.7, 0.9))
static func dish(_vessel: String, parts: Array[String], dirty: bool) -> Node3D:
	return _box(Vector3(0.45, 0.1 + 0.05 * parts.size(), 0.45), Color.SADDLE_BROWN if dirty else Color.WHITE)
static func station(code: String) -> Node3D:
	return StationVisuals.make(code)
static func character(index: int) -> CharacterVisual:
	return CharacterVisual.new(index)
static func environment(level: LevelConfig) -> Node3D:
	return EnvironmentVisuals.make(level)
static func icon(_recipe_id: String) -> Texture2D: return PlaceholderTexture2D.new()
static func part_icon(_key: String) -> Texture2D: return PlaceholderTexture2D.new()
static func fx(fx_name: StringName, parent: Node3D, at: Vector3) -> void:
	FxVisuals.play(fx_name, parent, at)
