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
	return _node(item_mesh(item_file(key)), key)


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
	var milk: bool = _take(left, "sua_dac") != ""
	var coffee: bool = _take(left, "ca_phe") != ""
	var ice: bool = _take(left, "da") != ""
	var level: float = 0.032
	if milk:
		out.append(_at("cup_milk"))
		level = 0.115
	if coffee:
		out.append(_at("cup_coffee_over_milk" if milk else "cup_coffee"))
		level = 0.31 if milk else 0.255
	if ice:
		if milk or coffee:
			out.append(_at("cup_ice", Vector3(0, level, 0)))
		else:
			out.append(_at("cup_ice_only"))
	if milk and coffee and ice:
		out.append(_at("cup_straw"))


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
