extends GutTest
## The eight looks of a cook: one rig, one size, shirts in the colour of the seat.

const PARTS: Array[String] = ["Body", "Head", "EyeL", "EyeR", "ArmL", "ArmR", "LegL", "LegR", "Knife", "Sponge"]
const DT: float = 1.0 / 60.0


func _cook(look: int, seat: int = -1) -> CharacterVisual:
	var c: CharacterVisual = Visuals.character(look, seat)
	add_child_autofree(c)
	c.set_process(false)
	return c


## Bounds of every visible mesh, in the cook's own space.
func _bounds(c: CharacterVisual) -> AABB:
	var out := AABB()
	var first: bool = true
	for mi: MeshInstance3D in ArtLib.meshes(c):
		if not mi.is_visible_in_tree():
			continue
		var box: AABB = c.global_transform.affine_inverse() * mi.global_transform * mi.get_aabb()
		out = box if first else out.merge(box)
		first = false
	return out


## The seat parts (UV.y in the model) found under one node of the rig.
func _seat_parts(node: Node3D) -> Array[int]:
	var found: Array[int] = []
	var mesh: Mesh = (node as MeshInstance3D).mesh
	for s: int in mesh.get_surface_count():
		var uvs: PackedVector2Array = mesh.surface_get_arrays(s)[Mesh.ARRAY_TEX_UV]
		for uv: Vector2 in uvs:
			var part: int = roundi(uv.y)
			if part > 0 and part not in found:
				found.append(part)
	return found


func _shirt(c: CharacterVisual) -> Vector3:
	var body := ArtLib.find(c, "Body") as MeshInstance3D
	return (body.material_override as ShaderMaterial).get_shader_parameter(&"shirt")


func test_there_are_eight_looks() -> void:
	assert_eq(CharacterVisual.LOOKS, PlayerSlot.LOOKS)
	for look: int in CharacterVisual.LOOKS:
		assert_true(ResourceLoader.exists("res://assets/models/characters/char_%d.glb" % look), "look %d" % look)


func test_every_look_has_the_nodes_the_animation_needs() -> void:
	for look: int in CharacterVisual.LOOKS:
		var c: CharacterVisual = _cook(look)
		for part: String in PARTS:
			assert_not_null(ArtLib.find(c, part), "look %d: %s" % [look, part])
		assert_eq(ArtLib.find(c, "Knife").get_parent(), ArtLib.find(c, "ArmR"), "look %d" % look)
		assert_eq(ArtLib.find(c, "EyeL").get_parent(), ArtLib.find(c, "Head"), "look %d" % look)


func test_same_size_and_hand_position() -> void:
	var first: CharacterVisual = _cook(0)
	for look: int in CharacterVisual.LOOKS:
		var c: CharacterVisual = _cook(look)
		var box: AABB = _bounds(c)
		assert_between(box.position.y, -0.03, 0.03, "look %d stands on the floor" % look)
		assert_between(box.end.y, 1.4, 1.8, "look %d: height" % look)
		assert_lt(box.end.y, CookMarker.HEIGHT, "look %d is under the marker" % look)
		assert_lt(box.size.x, 1.25, "look %d: width" % look)
		assert_eq(c.hand.position, CharacterVisual.HAND_REST, "look %d" % look)
		for part: String in ["Body", "Head", "ArmL", "ArmR", "LegL", "LegR"]:
			assert_almost_eq(ArtLib.find(c, part).position, ArtLib.find(first, part).position,
				Vector3.ONE * 0.001, "look %d: %s" % [look, part])


func test_every_look_wears_the_shirt_of_the_seat() -> void:
	for look: int in CharacterVisual.LOOKS:
		var seen: Array[Vector3] = []
		for seat: int in 4:
			var c: CharacterVisual = _cook(look, seat)
			for part: String in ["Body", "ArmL", "ArmR"]:
				var parts: Array[int] = _seat_parts(ArtLib.find(c, part))
				assert_has(parts, 1, "look %d: shirt on %s" % [look, part])
				assert_has(parts, 2, "look %d: shirt trim on %s" % [look, part])
				var mi := ArtLib.find(c, part) as MeshInstance3D
				assert_eq(mi.material_override, ArtLib.seat_material(seat), "look %d seat %d" % [look, seat])
			var colour: Color = ArtLib.SHIRTS[seat]
			assert_eq(_shirt(c), Vector3(colour.r, colour.g, colour.b), "look %d seat %d" % [look, seat])
			assert_does_not_have(seen, _shirt(c), "look %d: seats differ" % look)
			seen.append(_shirt(c))


func test_without_a_seat_the_look_picks_one() -> void:
	for look: int in CharacterVisual.LOOKS:
		var body := ArtLib.find(_cook(look), "Body") as MeshInstance3D
		assert_eq(body.material_override, ArtLib.seat_material(look % 4), "look %d" % look)


func test_hat_band_and_aprons_that_follow_the_seat() -> void:
	assert_has(_seat_parts(ArtLib.find(_cook(1), "Head")), 1, "the band of the bucket hat")
	assert_has(_seat_parts(ArtLib.find(_cook(1), "Body")), 3)
	assert_has(_seat_parts(ArtLib.find(_cook(2), "Body")), 4)
	# the yellow and green aprons stay only in their own seat
	for seat: int in 4:
		var m: ShaderMaterial = ArtLib.seat_material(seat)
		var yellow: Vector3 = m.get_shader_parameter(&"apron_yellow")
		var green: Vector3 = m.get_shader_parameter(&"apron_green")
		assert_eq(is_equal_approx(yellow.x, ArtLib.APRON_YELLOW.r) and is_equal_approx(yellow.z, ArtLib.APRON_YELLOW.b),
			seat == 1, "yellow apron, seat %d" % seat)
		assert_eq(is_equal_approx(green.x, ArtLib.APRON_GREEN.r), seat == 2, "green apron, seat %d" % seat)


func test_all_actions_run_for_every_look() -> void:
	var hands: Dictionary = {}
	for look: int in CharacterVisual.LOOKS:
		var c: CharacterVisual = _cook(look)
		# every cook starts the clock somewhere else; the same moment makes hands comparable
		c._time = 0.0
		var steps: Array[Callable] = [
			func() -> void: c.set_motion(1.0),
			func() -> void:
				c.set_motion(0.0)
				c.set_action(&"chop"),
			func() -> void: c.set_action(&"wash"),
			func() -> void: c.set_action(&"roll"),
			func() -> void: c.set_action(&"spray"),
			func() -> void:
				c.set_action(&"")
				c.set_carrying(true),
			func() -> void: c.set_aiming(true),
			func() -> void: c.play_throw(),
			func() -> void: c.play_catch(),
			func() -> void: c.play_hit(1.0),
			func() -> void: c.play_dash(),
			func() -> void: c.cheer(),
		]
		for i: int in steps.size():
			steps[i].call()
			for f: int in 6:
				c.advance(DT)
			assert_true(c.hand.position.is_finite(), "look %d step %d" % [look, i])
			assert_true(_bounds(c).size.is_finite(), "look %d step %d" % [look, i])
			if not hands.has(i):
				hands[i] = c.hand.position
			assert_almost_eq(c.hand.position, hands[i] as Vector3, Vector3.ONE * 0.002,
				"look %d step %d: the hand is where everybody's is" % [look, i])
			for f: int in 80:
				c.advance(DT)


func test_marker_pops_and_stays_over_the_head() -> void:
	var m := Visuals.cook_marker(Color("2f7de1")) as CookMarker
	add_child_autofree(m)
	m.set_process(false)
	var arrow := m.get_node("Arrow") as MeshInstance3D
	m.pop()
	assert_gt(arrow.scale.x, 1.5, "starts big")
	var low: float = INF
	for f: int in 180:
		m.advance(DT)
		low = minf(low, arrow.position.y)
	assert_almost_eq(arrow.scale.x, 1.0, 0.1, "settles")
	assert_gte(low, CookMarker.HEIGHT - 0.001, "never dips into the hats")
