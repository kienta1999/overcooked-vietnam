extends Node3D
## Contact sheet from the game camera angle.
## gd_render --resolution 1920x1080 res://tools/food/sheet.tscn -- <mode> <out.png>
## modes: items, dishes, steps, dirty, xv_a_items, xv_a_dishes, xv_a_steps

const ITEMS: Array[String] = [
	"banh_pho:whole:raw", "banh_pho:whole:cooked", "banh_pho:whole:burnt", "bun:whole:raw", "bun:whole:cooked",
	"bun:whole:burnt", "gio_heo:whole:raw", "gio_heo:whole:cooked",
	"gio_heo:whole:burnt", "banh_mi:whole:raw", "banh_mi:whole:cooked", "banh_mi:whole:burnt", "tom:whole:raw",
	"tom:whole:cooked", "tom:whole:burnt", "thit_bo:whole:raw",
	"thit_bo:chopped:raw", "hanh:whole:raw", "hanh:chopped:raw", "cha:whole:raw", "cha:chopped:raw",
	"dua_leo:whole:raw", "dua_leo:chopped:raw", "rau:whole:raw",
	"pate:whole:raw", "banh_trang:whole:raw", "sua_dac:whole:raw", "da:whole:raw", "nuoc_pho", "nuoc_hue", "ca_phe",
	"goi_cuon",
]

## Versions of a dish side by side, one family a row.
const XV_A_DISHES: Array[String] = [
	"pho_khong", "pho_bo_khong_rau", "pho_bo", "", "bun_bo_cha", "bun_bo", "", "",
	"ca_phe_den", "ca_phe_sua", "ca_phe_sua_da", "ca_phe_trung", "bun_cha_khong_rau", "bun_cha", "mi_quang_khong_tom", "mi_quang",
	"hu_tieu_khong_tom", "hu_tieu", "che_thach", "che_sau_rieng",
]


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var mode: String = args[0] if args.size() > 0 else "items"
	var out: String = args[1] if args.size() > 1 else "/tmp/sheet.png"
	var cells: Array = _cells(mode)
	var cols: int = {"items": 8, "dishes": 3, "steps": 8, "dirty": 4,
		"xv_a_items": 8, "xv_a_dishes": 4, "xv_a_steps": 8}[mode]
	var step: Vector2 = {"items": Vector2(0.56, 0.56), "dishes": Vector2(0.68, 0.68), "steps": Vector2(0.62, 0.66),
		"dirty": Vector2(0.64, 0.64), "xv_a_items": Vector2(0.56, 0.56), "xv_a_dishes": Vector2(0.66, 0.66),
		"xv_a_steps": Vector2(0.62, 0.66)}[mode]
	var rows: int = ceili(cells.size() / float(cols))
	for i: int in cells.size():
		var n: Node3D = cells[i]
		add_child(n)
		n.position = Vector3((i % cols - (cols - 1) / 2.0) * step.x, 0, (i / cols - (rows - 1) / 2.0) * step.y)
	_stage()
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = 24.0
	var width: float = cols * step.x
	var height: float = rows * step.y * sin(deg_to_rad(55)) + 0.25
	var aspect: float = 16.0 / 9.0
	var span: float = maxf(height, width / aspect)
	var dist: float = span / (2.0 * tan(deg_to_rad(cam.fov / 2.0))) * 1.12
	var dir := Vector3(0, sin(deg_to_rad(55)), cos(deg_to_rad(55)))
	cam.position = Vector3(0, 0.07, 0) + dir * dist
	cam.look_at(Vector3(0, 0.07, 0))
	for f: int in 12:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out)
	print("saved ", out)
	get_tree().quit()


func _stage() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("6d5a4c")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("fff0dd")
	env.ambient_light_energy = 0.38
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.ssao_enabled = true
	env.ssao_radius = 0.12
	env.ssao_intensity = 1.5
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, -35, 0)
	sun.light_energy = 0.9
	sun.light_color = Color("fff3e0")
	sun.shadow_enabled = true
	sun.shadow_blur = 2.0
	sun.directional_shadow_max_distance = 20.0
	add_child(sun)
	var floor_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(30, 20)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("9a8270")
	mat.roughness = 0.85
	plane.material = mat
	floor_mesh.mesh = plane
	floor_mesh.position.y = -0.002
	add_child(floor_mesh)


func _dish(vessel: String, parts: Array, dirty: bool = false) -> Node3D:
	var typed: Array[String] = []
	typed.assign(parts)
	return Visuals.dish(vessel, typed, dirty)


func _cells(mode: String) -> Array:
	var out: Array = []
	var bp := "banh_pho:whole:cooked"
	var bo := "thit_bo:chopped:raw"
	var h := "hanh:chopped:raw"
	var bun := "bun:whole:cooked"
	var gio := "gio_heo:whole:cooked"
	var cha := "cha:chopped:raw"
	var bm := "banh_mi:whole:cooked"
	var pate := "pate:whole:raw"
	var cuke := "dua_leo:chopped:raw"
	var rau := "rau:whole:raw"
	var milk := "sua_dac:whole:raw"
	var ice := "da:whole:raw"
	var full: Array = [
		["bowl", [bp, bo, h, "nuoc_pho"]], ["bowl", [bun, gio, cha, "nuoc_hue"]], ["plate", [bm, pate, cha, cuke, rau]],
		["plate", ["goi_cuon"]], ["cup", ["ca_phe", milk, ice]],
	]
	match mode:
		"items":
			for key: String in ITEMS:
				out.append(Visuals.item(key))
		"dishes":
			for d: Array in full:
				out.append(_dish(d[0], d[1]))
			out.append(_dish("roll", ["banh_trang:whole:raw", "tom:whole:cooked", bun, rau]))
		"steps":
			for d: Array in [
				["bowl", []], ["bowl", [bp]], ["bowl", ["nuoc_pho"]], ["bowl", [bo]], ["bowl", [bp, bo]],
				["bowl", [bp, "nuoc_pho"]], ["bowl", [bo, h, "nuoc_pho"]], ["bowl", [h]],
				["bowl", [bun]], ["bowl", ["nuoc_hue"]], ["bowl", [gio, cha]], ["bowl", [bun, gio, "nuoc_hue"]],
				["plate", []], ["plate", [bm]], ["plate", [bm, pate]], ["plate", [bm, pate, cha]],
				["plate", [bm, cuke, rau]], ["plate", [pate, cha, cuke, rau]], ["cup", []], ["cup", [milk]],
				["cup", ["ca_phe"]], ["cup", [ice]], ["cup", ["ca_phe", milk]], ["cup", [milk, ice]],
				["cup", ["ca_phe", ice]], ["roll", []], ["roll", ["banh_trang:whole:raw"]], ["roll", [bun, rau]],
				["roll", ["banh_trang:whole:raw", "tom:whole:cooked"]], ["roll", ["banh_trang:whole:raw", bun, rau]],
				["roll", ["goi_cuon"]], ["cup", ["ca_phe", milk, ice]],
			]:
				out.append(_dish(d[0], d[1]))
		"xv_a_items":
			for key: String in preload("res://tools/food/icons.gd").XV_A_KEYS:
				out.append(Visuals.item(key))
		"xv_a_dishes":
			var book: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/recipes.json"))
			for id: String in XV_A_DISHES:
				out.append(Node3D.new() if id == "" else _dish(book[id]["vessel"], book[id]["parts"]))
		"xv_a_steps":
			var nb := "bun:whole:cooked"
			var tn := "thit_nuong:whole:cooked"
			var mq := "soi_mi:whole:cooked"
			var ht := "hu_tieu_kho:whole:cooked"
			var tom := "tom:whole:cooked"
			var mince := "thit_bam:whole:cooked"
			var eg := "trung:chopped:raw"
			var sr := "sau_rieng:chopped:raw"
			var th := "thach:chopped:raw"
			for d: Array in [
				["bowl", ["nuoc_cham"]], ["bowl", [tn]], ["bowl", [rau]], ["bowl", [nb, rau]], ["bowl", [tn, "nuoc_cham"]],
				["bowl", [mq]], ["bowl", ["nuoc_quang"]], ["bowl", [tom]], ["bowl", [mq, tom]], ["bowl", [tom, rau, "nuoc_quang"]],
				["bowl", [ht]], ["bowl", ["nuoc_hu_tieu"]], ["bowl", [mince]], ["bowl", [mince, h]], ["bowl", [ht, tom, h]],
				["bowl", [tom, mince, "nuoc_hu_tieu"]], ["cup", [eg]], ["cup", [eg, milk]], ["cup", [eg, "ca_phe"]],
				["cup", [sr]], ["cup", [th]], ["cup", ["nuoc_dua"]], ["cup", [sr, th]], ["cup", [sr, "nuoc_dua"]],
				["cup", [th, ice]], ["cup", [sr, ice]], ["cup", [sr, th, "nuoc_dua"]], ["cup", ["nuoc_dua", ice]],
			]:
				out.append(_dish(d[0], d[1]))
		"dirty":
			for v: String in ["bowl", "plate", "cup"]:
				out.append(_dish(v, [], true))
			out.append(_dish("bowl", []))
	return out
