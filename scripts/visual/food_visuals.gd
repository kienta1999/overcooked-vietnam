class_name FoodVisuals extends RefCounted
## Food, vessels and icons. Meshes come from assets/models/food/ (tools/food/build_food.py).
## Every mesh is cached; a dish is merged into one mesh with at most three surfaces.

const DIR := "res://assets/models/food/"
const ICON_DIR := "res://assets/ui/icons/"
const PLATE_Z := 0.024
const BM_CUT := 0.052
const BROTH_Z := 0.15

static var _meshes: Dictionary = {}
static var _dishes: Dictionary = {}
static var _materials: Dictionary = {}


static func item(key: String) -> Node3D:
	var file: String = item_file(key)
	# A fire burns raw and chopped things too, and most of those have no burnt model of their own.
	if key.ends_with(":burnt") and not file.ends_with("_burnt"):
		return _node(_charred_mesh(file), key)
	return _node(item_mesh(file), key)


static func dish(vessel: String, parts: Array[String], dirty: bool) -> Node3D:
	var sorted: Array[String] = parts.duplicate()
	sorted.sort()
	var cache_key: String = "%s|%s|%s" % [vessel, ",".join(sorted), dirty]
	if not _dishes.has(cache_key):
		_dishes[cache_key] = _merge(_layout(vessel, sorted, dirty))
	return _node(_dishes[cache_key], vessel)


static func icon(recipe_id: String) -> Texture2D:
	return _texture("dish_" + recipe_id)


static func part_icon(key: String) -> Texture2D:
	return _texture(item_file(key))


## Model / icon file name for a part key. States the game cannot reach fall back to a close one.
static func item_file(key: String) -> String:
	var bits: PackedStringArray = key.split(":")
	var id: String = bits[0]
	var tries: Array[String] = [key.replace(":", "_")]
	if bits.size() == 3:
		tries.append("%s_%s_raw" % [id, bits[1]])
		tries.append("%s_whole_%s" % [id, bits[2]])
		tries.append("%s_chopped_raw" % id)
	tries.append_array([id + "_whole_raw", id])
	for name: String in tries:
		if ResourceLoader.exists(DIR + name + ".glb"):
			return name
	push_warning("FoodVisuals: no model for " + key)
	return "da_whole_raw"


static func _texture(name: String) -> Texture2D:
	return load(ICON_DIR + name + ".png") as Texture2D


static func _node(mesh: Mesh, label: String) -> Node3D:
	var root := Node3D.new()
	root.name = label.replace(":", "_")
	var body := MeshInstance3D.new()
	body.name = "Mesh"
	body.mesh = mesh
	root.add_child(body)
	return root


static func _material(kind: String) -> StandardMaterial3D:
	if _materials.has(kind):
		return _materials[kind]
	var m := StandardMaterial3D.new()
	m.resource_name = kind
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 0.72
	if kind == "food_gloss":
		m.roughness = 0.36
	elif kind == "food_clear":
		m.roughness = 0.2
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_materials[kind] = m
	return m


static func item_mesh(name: String) -> ArrayMesh:
	if _meshes.has(name):
		return _meshes[name]
	var scene: PackedScene = load(DIR + name + ".glb")
	var root: Node = scene.instantiate()
	var found: Array[Node] = root.find_children("*", "MeshInstance3D", true, false)
	var mesh: ArrayMesh = (found[0] as MeshInstance3D).mesh.duplicate() as ArrayMesh
	root.free()
	for s: int in mesh.get_surface_count():
		var source: Material = mesh.surface_get_material(s)
		mesh.surface_set_material(s, _material(source.resource_name))
	_meshes[name] = mesh
	return mesh


## The same model burnt: nearly black, a little of its own colour left so it can be told apart,
## with flecks of grey ash.
static func _charred_mesh(name: String) -> ArrayMesh:
	var key: String = name + "#burnt"
	if _meshes.has(key):
		return _meshes[key]
	var source: ArrayMesh = item_mesh(name)
	var out := ArrayMesh.new()
	for s: int in source.get_surface_count():
		var arrays: Array = source.surface_get_arrays(s)
		var at: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var colours: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
		for i: int in colours.size():
			var c: Color = colours[i]
			var fleck: float = sin(at[i].x * 71.0) * sin(at[i].z * 83.0) * sin(at[i].y * 97.0 + 1.3)
			var char_colour := Color(0.36, 0.32, 0.29) if fleck > 0.3 else Color(0.11, 0.075, 0.06)
			var light: float = 0.55 + 0.55 * c.get_luminance()
			var burnt: Color = c.lerp(char_colour * light, 0.86)
			burnt.a = c.a
			colours[i] = burnt
		arrays[Mesh.ARRAY_COLOR] = colours
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		out.surface_set_material(s, source.surface_get_material(s))
	_meshes[key] = out
	return out


## pieces: Array of [file name, Transform3D]
static func _merge(pieces: Array) -> ArrayMesh:
	var tools: Dictionary = {}
	for piece: Array in pieces:
		var mesh: ArrayMesh = item_mesh(piece[0])
		for s: int in mesh.get_surface_count():
			var kind: String = mesh.surface_get_material(s).resource_name
			if not tools.has(kind):
				var st := SurfaceTool.new()
				st.begin(Mesh.PRIMITIVE_TRIANGLES)
				tools[kind] = st
			(tools[kind] as SurfaceTool).append_from(mesh, s, piece[1])
	var out := ArrayMesh.new()
	# transparent last so it is drawn over the contents
	for kind: String in ["food_matte", "food_gloss", "food_clear"]:
		if tools.has(kind):
			(tools[kind] as SurfaceTool).set_material(_material(kind))
			(tools[kind] as SurfaceTool).commit(out)
	return out


static func _at(name: String, pos := Vector3.ZERO, scale := 1.0, yaw := 0.0) -> Array:
	var basis := Basis(Vector3.UP, deg_to_rad(yaw)).scaled(Vector3.ONE * scale)
	return [name, Transform3D(basis, pos)]


static func _layout(vessel: String, parts: Array[String], dirty: bool) -> Array:
	var kind: String = "cup" if vessel == "glass" else vessel
	if not ["bowl", "plate", "cup", "roll"].has(kind):
		kind = "plate"
	var out: Array = [_at("v_" + kind + ("_dirty" if dirty and kind != "roll" else ""))]
	if dirty:
		return out
	var left: Array[String] = parts.duplicate()
	match kind:
		"bowl":
			_bowl(left, out)
		"plate":
			_plate(left, out)
		"cup":
			_cup(left, out)
		"roll":
			_roll(left, out)
	# anything unexpected is still shown, lined up on top
	var y: float = 0.16 if kind == "bowl" else 0.05
	for i: int in left.size():
		var x: float = (i - (left.size() - 1) / 2.0) * 0.13
		out.append(_at(item_file(left[i]), Vector3(x, y, 0.0), 0.5))
	return out


## Removes the first key with this id from the list and returns it ("" if absent).
static func _take(left: Array[String], id: String) -> String:
	for i: int in left.size():
		if left[i].get_slice(":", 0) == id:
			var key: String = left[i]
			left.remove_at(i)
			return key
	return ""


static func _bowl(left: Array[String], out: Array) -> void:
	var cham: bool = _take(left, "nuoc_cham") != ""
	var quang: bool = _take(left, "nuoc_quang") != ""
	var hutieu: bool = _take(left, "nuoc_hu_tieu") != ""
	var patty: bool = _take(left, "thit_nuong") != ""
	var herbs: bool = _take(left, "rau") != ""
	var mi: bool = _take(left, "soi_mi") != ""
	var thin: bool = _take(left, "hu_tieu_kho") != ""
	var mince: bool = _take(left, "thit_bam") != ""
	var shrimp: bool = _take(left, "tom") != ""
	if cham or patty or (herbs and not (quang or mi or shrimp)):
		_bun_cha(cham, patty, _take(left, "bun") != "", herbs, out)
	elif quang or hutieu or mi or thin or mince or shrimp:
		_noodle_soup(quang, hutieu, mi, thin, mince, shrimp, herbs, _take(left, "hanh") != "", out)
	else:
		_pho_bun_bo(left, out)


static func _bun_cha(sauce: bool, patty: bool, bun: bool, herbs: bool, out: Array) -> void:
	if sauce:
		out.append(_at("fill_broth_cham"))
	if bun:
		out.append(_at("fill_bun_side"))
	if patty:
		out.append(_at("fill_patty", Vector3(0, 0.0 if sauce else -0.055, 0)))
	if herbs:
		# alone in the bowl they lie on its floor
		var alone: bool = not (sauce or patty or bun)
		out.append(_at("fill_herbs_cham", Vector3(-0.07, -0.11, 0.07) if alone else Vector3.ZERO))


static func _noodle_soup(quang: bool, hutieu: bool, mi: bool, thin: bool, mince: bool, shrimp: bool, herbs: bool,
		scallion: bool, out: Array) -> void:
	if quang:
		out.append(_at("fill_broth_quang"))
	if hutieu:
		out.append(_at("fill_broth_hutieu"))
	if mi:
		out.append(_at("fill_noodle_mi"))
	if thin:
		out.append(_at("fill_noodle_hutieu"))
	# without noodles or broth the toppings drop towards the bowl floor
	var drop := Vector3(0, 0.0 if mi or thin else (-0.04 if quang or hutieu else -0.11), 0)
	if mince:
		out.append(_at("fill_bowl_thit_bam", drop))
	if shrimp:
		out.append(_at("fill_shrimp", drop))
	if herbs:
		out.append(_at("fill_herbs_quang", drop))
	if scallion:
		out.append(_at("fill_hanh_hutieu", drop))
	if quang and mi and shrimp and herbs:
		out.append(_at("fill_garnish_quang"))
	elif hutieu and thin and mince and shrimp and scallion:
		out.append(_at("fill_garnish_hutieu"))


static func _pho_bun_bo(left: Array[String], out: Array) -> void:
	var pho: bool = _take(left, "nuoc_pho") != ""
	var hue: bool = _take(left, "nuoc_hue") != ""
	var broth: bool = pho or hue
	var rice: bool = _take(left, "banh_pho") != ""
	var round_noodle: bool = _take(left, "bun") != ""
	var beef: bool = _take(left, "thit_bo") != ""
	var scallion: bool = _take(left, "hanh") != ""
	var hock: bool = _take(left, "gio_heo") != ""
	var cha: bool = _take(left, "cha") != ""
	if broth:
		out.append(_at("fill_broth_pho" if pho else "fill_broth_hue"))
	if rice:
		out.append(_at("fill_noodle_pho"))
	if round_noodle:
		out.append(_at("fill_noodle_bun"))
	# toppings rest on the broth, else on the noodles, else on the bowl floor
	var y: float = BROTH_Z
	var s: float = 1.0
	var back: float = 0.0
	if not broth:
		if rice or round_noodle:
			y = 0.138
		else:
			y = 0.055
			s = 0.82
			back = -0.04
	if beef:
		out.append(_at("fill_beef_cooked" if broth else "fill_beef_raw", Vector3(0, y, back), s))
	if hock:
		out.append(_at("fill_hock", Vector3(0, y, back), s))
	if cha:
		out.append(_at("fill_cha", Vector3(0, y, back), s))
	if scallion:
		out.append(_at("fill_hanh", Vector3(0, y, back), s))
	if pho and rice and beef and scallion:
		out.append(_at("fill_garnish_pho", Vector3(0, BROTH_Z, 0)))
	elif hue and round_noodle and hock and cha:
		out.append(_at("fill_garnish_hue", Vector3(0, BROTH_Z, 0)))


static func _plate(left: Array[String], out: Array) -> void:
	if _take(left, "goi_cuon") != "":
		out.append(_at("plate_goi_cuon"))
		return
	if _take(left, "goi_cuon_chay") != "":
		out.append(_at("plate_goi_cuon_chay"))
		return
	for dish_plate: Dictionary in XV_PLATES:
		if _plate_xv(dish_plate, left, out):
			return
	var bread: bool = _take(left, "banh_mi") != ""
	if bread:
		out.append(_at("bm_bread"))
	# fillings sit on the cut face of the bread, or on the plate without it
	var base: float = PLATE_Z + (BM_CUT if bread else 0.0)
	var count: int = 0
	for pair: Array in [["pate", "bm_pate"], ["cha", "bm_cha"], ["dua_leo", "bm_cuke"], ["rau", "bm_rau"]]:
		if _take(left, pair[0]) != "":
			out.append(_at(pair[1], Vector3(0, base, 0)))
			count += 1
	if bread and count == 4:
		out.append(_at("bm_garnish", Vector3(0, base, 0)))


## Xuyen Viet plates. "sign": ids only this dish puts on a plate. "parts": id -> piece, each with its own
## place, so nothing moves when the next part arrives. "garnish" only on the fullest version ("full" ids).
const XV_PLATES: Array[Dictionary] = [
	{"sign": ["cuon_nong", "nuoc_cham"], "parts": {"cuon_nong": "pl_cuon", "cha": "pl_cha", "nuoc_cham": "pl_cham"},
		"full": ["cuon_nong", "cha", "nuoc_cham"], "garnish": "pl_shallot"},
	{"sign": ["nem_lui", "banh_trang", "tuong_dau"], "parts": {"nem_lui": "pl_nem", "banh_trang": "pl_paper",
		"rau": "pl_rau_nem", "tuong_dau": "pl_peanut"}},
	{"sign": ["com_nghe", "ga"], "parts": {"com_nghe": "pl_rice_yellow", "ga": "pl_ga", "dua_leo": "pl_cuke_ga",
		"rau": "pl_rau_ga"}, "full": ["com_nghe", "ga", "dua_leo", "rau"], "garnish": "pl_onion"},
	{"sign": ["bot_xeo", "tom", "gia"], "parts": {"bot_xeo": "pl_xeo", "tom": "pl_xeo_tom", "gia": "pl_xeo_gia",
		"rau": "pl_rau_xeo"}},
	{"sign": ["com_tam", "suon", "trung"], "parts": {"com_tam": "pl_rice_white", "suon": "pl_suon",
		"trung": "pl_egg", "dua_leo": "pl_cuke_tam"}, "full": ["com_tam", "suon", "trung", "dua_leo"],
		"garnish": "pl_tam_garnish"},
]


static func _plate_xv(dish_plate: Dictionary, left: Array[String], out: Array) -> bool:
	var ids: Array = left.map(func(key: String) -> String: return key.get_slice(":", 0))
	if not dish_plate["sign"].any(func(id: String) -> bool: return ids.has(id)):
		return false
	var full: Array = dish_plate.get("full", [])
	var complete: bool = not full.is_empty() and full.all(func(id: String) -> bool: return ids.has(id))
	for id: String in dish_plate["parts"]:
		if _take(left, id) != "":
			# sliced chicken lies on the rice, or flat on the plate without it
			var drop: float = -0.085 if id == "ga" and not ids.has("com_nghe") else 0.0
			out.append(_at(dish_plate["parts"][id], Vector3(0, drop, 0)))
	if complete:
		out.append(_at(dish_plate["garnish"]))
	return true


static func _cup(left: Array[String], out: Array) -> void:
	var durian: bool = _take(left, "sau_rieng") != ""
	var jelly: bool = _take(left, "thach") != ""
	var coconut: bool = _take(left, "nuoc_dua") != ""
	if durian or jelly or coconut:
		_che(durian, jelly, coconut, _take(left, "da") != "", out)
		return
	var milk: bool = _take(left, "sua_dac") != ""
	var coffee: bool = _take(left, "ca_phe") != ""
	var egg: bool = _take(left, "trung") != ""
	var ice: bool = _take(left, "da") != ""
	var level: float = 0.032
	if milk:
		out.append(_at("cup_milk"))
		level = 0.115
	if coffee:
		out.append(_at("cup_coffee_over_milk" if milk else "cup_coffee"))
		level = 0.31 if milk else 0.255
	if egg:
		if milk and coffee:
			out.append(_at("cup_egg_top"))
		elif coffee:
			out.append(_at("cup_egg_coffee"))
		else:
			out.append(_at("cup_egg_milk" if milk else "cup_egg_low"))
		level += 0.1
	if ice:
		if milk or coffee or egg:
			out.append(_at("cup_ice", Vector3(0, level, 0)))
		else:
			out.append(_at("cup_ice_only"))
	if milk and coffee and ice:
		out.append(_at("cup_straw"))


static func _che(durian: bool, jelly: bool, coconut: bool, ice: bool, out: Array) -> void:
	if durian:
		out.append(_at("cup_durian"))
	if jelly:
		out.append(_at("cup_thach", Vector3(0, 0.07 if durian else 0.0, 0)))
	if coconut:
		out.append(_at("cup_coconut"))
	var top: float = 0.3 if coconut else (0.29 if jelly else 0.13)
	# the durian takes the middle of the top, so jelly sinks a little to leave it room
	if jelly:
		out.append(_at("cup_thach_top", Vector3(0, top - (0.025 if durian else 0.0), 0)))
	if durian:
		out.append(_at("cup_durian_top", Vector3(0, top + (0.025 if jelly else -0.02), 0)))
	if ice:
		if durian or jelly or coconut:
			out.append(_at("cup_che_ice", Vector3(0, top, 0)))


static func _roll(left: Array[String], out: Array) -> void:
	if _take(left, "goi_cuon") != "":
		out.append(_at("goi_cuon", Vector3(0, 0.025, 0)))
		return
	for id: String in ["cuon_nong", "goi_cuon_chay"]:
		if _take(left, id) != "":
			out.append(_at(id, Vector3(0, 0.025, 0)))
			return
	for pair: Array in [["banh_trang", "roll_paper"], ["bun", "roll_bun"], ["rau", "roll_rau"], ["tom", "roll_shrimp"],
			["bot_gao", "roll_sheet"], ["thit_bam", "roll_thit"]]:
		if _take(left, pair[0]) != "":
			out.append(_at(pair[1]))
