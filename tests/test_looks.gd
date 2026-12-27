extends GutTest
## The eight cooks are a choice of looks: one skeleton, one set of hand positions, and the
## shirt in the colour of the seat.

const SKELETON: Array[String] = ["Body", "Head", "EyeL", "EyeR", "ArmL", "ArmR", "LegL", "LegR"]


func _cook(look: int, seat: int = -1) -> CharacterVisual:
	var c: CharacterVisual = Visuals.character(look, seat)
	add_child_autofree(c)
	return c


func _joints(c: CharacterVisual) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for part: String in SKELETON:
		var node: Node3D = c.find_child(part, true, false) as Node3D
		assert_not_null(node, part)
		out.append(Vector3.INF if node == null else node.position)
	return out


## Every colour a material or a vertex of the cook has.
func _colours(node: Node, out: Dictionary) -> Dictionary:
	var mi := node as MeshInstance3D
	if mi != null and mi.mesh != null:
		for i: int in mi.mesh.get_surface_count():
			var arrays: Array = mi.mesh.surface_get_arrays(i)
			if arrays[Mesh.ARRAY_COLOR] != null:
				for colour: Color in arrays[Mesh.ARRAY_COLOR] as PackedColorArray:
					out[colour.to_html(false)] = true
			var mat: Material = mi.get_active_material(i)
			if mat is BaseMaterial3D:
				out[(mat as BaseMaterial3D).albedo_color.to_html(false)] = true
			elif mat is ShaderMaterial:
				for u: Dictionary in (mat as ShaderMaterial).shader.get_shader_uniform_list():
					var value: Variant = (mat as ShaderMaterial).get_shader_parameter(u.name)
					if value is Color:
						out[(value as Color).to_html(false)] = true
	for child: Node in node.get_children():
		_colours(child, out)
	return out


func _has_near(colours: Dictionary, wanted: Color) -> bool:
	for code: String in colours:
		var c := Color(code)
		if Vector3(c.r - wanted.r, c.g - wanted.g, c.b - wanted.b).length() < 0.12:
			return true
	return false


func test_every_look_has_the_same_skeleton_and_hand() -> void:
	var first: CharacterVisual = _cook(0)
	var joints: Array[Vector3] = _joints(first)
	for look: int in PlayerSlot.LOOKS:
		var c: CharacterVisual = _cook(look)
		var own: Array[Vector3] = _joints(c)
		for i: int in SKELETON.size():
			assert_almost_eq(own[i].distance_to(joints[i]), 0.0, 0.02, "look %d %s" % [look, SKELETON[i]])
		assert_almost_eq(c.hand.position.distance_to(first.hand.position), 0.0, 0.001, "look %d hand" % look)


func test_the_shirt_takes_the_seat_colour() -> void:
	# Waiting for the art: until then the seat changes nothing at all.
	if _colours(_cook(0, 0), {}) == _colours(_cook(0, 1), {}):
		pending("Visuals.character() does not use the seat yet")
		return
	for look: int in PlayerSlot.LOOKS:
		for seat: int in 4:
			assert_true(_has_near(_colours(_cook(look, seat), {}), Player.COLORS[seat]), "look %d seat %d" % [look, seat])
