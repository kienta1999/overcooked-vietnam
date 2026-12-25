class_name HazardArt extends RefCounted
## Gets the hazard models from Visuals.hazard, or plain boxes while it does not exist.

static var _made_by_art: int = -1


static func make(kind: StringName, variant: int, length: float) -> Node3D:
	var visuals: Script = load("res://scripts/visual/visuals.gd")
	if _made_by_art < 0:
		_made_by_art = 0
		for m: Dictionary in visuals.get_script_method_list():
			if m.name == "hazard":
				_made_by_art = 1
	if _made_by_art == 1:
		return visuals.call(&"hazard", kind, variant)
	return _box(kind, length)


static func _box(kind: StringName, length: float) -> Node3D:
	var size := Vector3(0.5, 0.9, length)
	var color := Color("2f6f8f")
	if kind == &"train":
		size = Vector3(1.7, 1.3, length)
		color = Color("a8332b")
	elif kind == &"boat":
		size = Vector3(0.7, 0.35, 0.95)
		color = Color("7a4a26")
	var mesh := BoxMesh.new()
	mesh.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mesh.material = mat
	var body := MeshInstance3D.new()
	body.mesh = mesh
	body.position.y = size.y / 2.0
	var root := Node3D.new()
	root.add_child(body)
	if kind == &"boat":
		var top := Marker3D.new()
		top.name = "Top"
		top.position.y = size.y + 0.02
		root.add_child(top)
	return root
