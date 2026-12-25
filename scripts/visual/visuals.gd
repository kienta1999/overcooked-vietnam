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
	return FoodVisuals.item(key)
static func dish(vessel: String, parts: Array[String], dirty: bool) -> Node3D:
	return FoodVisuals.dish(vessel, parts, dirty)
static func station(code: String) -> Node3D:
	var n := _box(Vector3(1, 0.9, 1), Color.from_hsv((code.hash() % 100) / 100.0, 0.4, 0.7))
	var t := Marker3D.new()
	t.name = "Top"
	t.position.y = 0.9
	n.add_child(t)
	return n
static func character(_index: int) -> CharacterVisual:
	return CharacterVisual.new()
static func environment(_level: LevelConfig) -> Node3D:
	var n := Node3D.new()
	var l := DirectionalLight3D.new()
	l.rotation_degrees = Vector3(-55, 30, 0)
	l.shadow_enabled = true
	n.add_child(l)
	return n
static func icon(recipe_id: String) -> Texture2D: return FoodVisuals.icon(recipe_id)
static func part_icon(key: String) -> Texture2D: return FoodVisuals.part_icon(key)
static func fx(_fx_name: StringName, _parent: Node3D, _at: Vector3) -> void: pass
