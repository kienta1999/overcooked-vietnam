extends Node
## Renders raw icon images from the food models (tools/food/make_icons.sh).
## User args: <out_dir>

const SIZE := 640
const KEYS: Array[String] = [
	"banh_pho:whole:raw", "banh_pho:whole:cooked", "banh_pho:whole:burnt", "thit_bo:whole:raw", "thit_bo:chopped:raw",
	"hanh:whole:raw", "hanh:chopped:raw", "bun:whole:raw", "bun:whole:cooked", "bun:whole:burnt", "gio_heo:whole:raw",
	"gio_heo:whole:cooked", "gio_heo:whole:burnt", "cha:whole:raw", "cha:chopped:raw", "banh_mi:whole:raw",
	"banh_mi:whole:cooked", "banh_mi:whole:burnt", "pate:whole:raw", "dua_leo:whole:raw", "dua_leo:chopped:raw",
	"rau:whole:raw", "banh_trang:whole:raw", "tom:whole:raw", "tom:whole:cooked", "tom:whole:burnt",
	"sua_dac:whole:raw", "da:whole:raw", "nuoc_pho", "nuoc_hue", "ca_phe", "goi_cuon",
	"suon:whole:raw", "suon:whole:cooked", "suon:whole:burnt", "bot_gao:whole:raw", "bot_gao:whole:cooked",
	"bot_gao:whole:burnt", "thit_bam:whole:raw", "thit_bam:whole:cooked", "thit_bam:whole:burnt",
	"nem_lui:whole:raw", "nem_lui:whole:cooked", "nem_lui:whole:burnt", "ga:whole:raw", "ga:whole:cooked",
	"ga:whole:burnt", "ga:chopped:raw", "ga:chopped:cooked", "ga:chopped:burnt", "bot_xeo:whole:raw",
	"bot_xeo:whole:cooked", "bot_xeo:whole:burnt", "com_tam", "com_nghe", "tuong_dau", "cuon_nong", "goi_cuon_chay",
]

## Xuyen Viet, bowls and glasses.
const XV_A_KEYS: Array[String] = [
	"thit_nuong:whole:raw", "thit_nuong:whole:cooked", "thit_nuong:whole:burnt", "trung:whole:raw", "trung:whole:cooked",
	"trung:whole:burnt", "trung:chopped:raw", "soi_mi:whole:raw", "soi_mi:whole:cooked", "soi_mi:whole:burnt",
	"hu_tieu_kho:whole:raw", "hu_tieu_kho:whole:cooked", "hu_tieu_kho:whole:burnt", "sau_rieng:whole:raw",
	"sau_rieng:chopped:raw", "thach:whole:raw", "thach:chopped:raw", "gia:whole:raw", "nuoc_cham", "nuoc_quang",
	"nuoc_hu_tieu", "nuoc_dua",
]


func _ready() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	var view := SubViewport.new()
	view.size = Vector2i(SIZE, SIZE)
	view.own_world_3d = true
	view.transparent_bg = true
	view.msaa_3d = Viewport.MSAA_8X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(view)
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("fff0dd")
	env.ambient_light_energy = 0.45
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	view.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -35, 0)
	sun.light_color = Color("fff3e0")
	sun.light_energy = 0.9
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 12.0
	view.add_child(sun)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	view.add_child(cam)

	var jobs: Dictionary = {}
	for key: String in KEYS + XV_A_KEYS:
		if _wanted(FoodVisuals.item_file(key)):
			jobs[FoodVisuals.item_file(key)] = Visuals.item(key)
	var book: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/recipes.json"))
	for id: String in book:
		if book[id]["vessel"] == "roll":
			continue
		if not _wanted("dish_" + id):
			continue
		var parts: Array[String] = []
		parts.assign(book[id]["parts"])
		jobs["dish_" + id] = Visuals.dish(book[id]["vessel"], parts, false)

	for name: String in jobs:
		var node: Node3D = jobs[name]
		view.add_child(node)
		_frame(cam, node, 58.0 if name.begins_with("dish_p") or name.begins_with("dish_b") or name.begins_with("dish_com") or name.begins_with("dish_nem") or _bowl_dish(book, name) else 48.0)
		for f: int in 4:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		view.get_texture().get_image().save_png("%s/%s.png" % [out, name])
		view.remove_child(node)
		node.queue_free()
	print("icons rendered: ", jobs.size())
	get_tree().quit()


func _bowl_dish(book: Dictionary, name: String) -> bool:
	var id: String = name.trim_prefix("dish_")
	return book.has(id) and book[id]["vessel"] == "bowl"


## ICONS_ONLY="a,b*": render just the icon names matching one of these (the other png files stay untouched).
func _wanted(name: String) -> bool:
	var only: PackedStringArray = OS.get_environment("ICONS_ONLY").split(",", false)
	return only.is_empty() or Array(only).any(func(o: String) -> bool: return name.match(o))


## Aim the orthographic camera so the model fills the frame.
func _frame(cam: Camera3D, node: Node3D, pitch: float) -> void:
	var mesh: Mesh = (node.get_child(0) as MeshInstance3D).mesh
	var dir := Vector3(0, sin(deg_to_rad(pitch)), cos(deg_to_rad(pitch)))
	var basis := Basis.looking_at(-dir)
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for s: int in mesh.get_surface_count():
		var verts: PackedVector3Array = mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]
		for v: Vector3 in verts:
			var p := Vector2(v.dot(basis.x), v.dot(basis.y))
			lo = lo.min(p)
			hi = hi.max(p)
	var centre: Vector2 = (lo + hi) / 2.0
	cam.size = maxf(hi.x - lo.x, hi.y - lo.y) * 1.14
	cam.transform = Transform3D(basis, basis.x * centre.x + basis.y * centre.y + dir * 4.0)
