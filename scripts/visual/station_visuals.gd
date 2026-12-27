class_name StationVisuals extends RefCounted
## Builds the station for a layout character. Front is +Z, counter top at 0.9 m.

const CODES: Dictionary = {
	"T": "table", "C": "chop", "P": "boil", "G": "grill", "F": "broth_pho", "H": "broth_hue",
	"K": "coffee", "R": "roll", "B": "tray", "D": "tray", "L": "tray", "V": "serve",
	"U": "return", "W": "sink", "X": "trash", "#": "planter", "M": "stand",
	"S": "pan", "E": "steamer", "A": "whisk", "J": "rice_white", "Y": "rice_yellow", "N": "sauce_cham",
	"Q": "broth_quang", "O": "broth_hutieu", "I": "coconut", "Z": "peanut",
}

## ingredient crate code -> [container model, part key shown]. One box, one big piece; the colour
## says the group (see docs/DECISIONS.md). Jelly shows its cubes and bread its baked crust, which read
## far better than the striped block and the pale loaf picked up from those crates.
const CRATES: Dictionary = {
	"b": ["crate_cold", "thit_bo:whole:raw"], "c": ["crate_cold", "cha:whole:raw"],
	"g": ["crate_cold", "gio_heo:whole:raw"], "o": ["crate_cold", "tom:whole:raw"],
	"w": ["crate_cold", "thit_nuong:whole:raw"], "y": ["crate_cold", "thit_bam:whole:raw"],
	"l": ["crate_cold", "nem_lui:whole:raw"], "k": ["crate_cold", "ga:whole:raw"],
	"e": ["crate_cold", "suon:whole:raw"], "i": ["crate_cold", "da:whole:raw"],
	"j": ["crate_cold", "thach:whole:raw"],
	"h": ["crate_veg", "hanh:whole:raw"], "r": ["crate_veg", "rau:whole:raw"],
	"d": ["crate_veg", "dua_leo:whole:raw"], "u": ["crate_veg", "sau_rieng:whole:raw"],
	"5": ["crate_veg_dark", "gia:whole:raw"],
	"a": ["crate_dry", "banh_pho:whole:raw"], "n": ["crate_dry", "bun:whole:raw"],
	"z": ["crate_dry", "soi_mi:whole:raw"], "6": ["crate_dry", "hu_tieu_kho:whole:raw"],
	"m": ["crate_dry", "banh_mi:whole:raw"], "t": ["crate_dry", "banh_trang:whole:raw"],
	"f": ["crate_dry", "bot_gao:whole:raw"], "x": ["crate_dry", "bot_xeo:whole:raw"],
	"q": ["crate_dry", "trung:whole:raw"], "s": ["crate_dry", "sua_dac:whole:raw"],
	"p": ["crate_dry", "pate:whole:raw"],
}

## How a piece lies in its crate, where the default (as modelled) reads badly: degrees of turn
## ("yaw"), then of leaning back to face the camera ("tilt").
const CRATE_POSE: Dictionary = {
	# long things lie on the diagonal, where there is room to draw them bigger
	"h": {"yaw": 40.0, "fill": 0.66}, "r": {"yaw": 40.0, "fill": 0.66}, "d": {"yaw": 40.0},
	"l": {"yaw": 15.0, "fill": 0.66}, "a": {"yaw": 40.0, "fill": 0.66}, "n": {"yaw": 40.0, "fill": 0.66},
	"z": {"yaw": 40.0, "fill": 0.66}, "6": {"yaw": 40.0, "fill": 0.66}, "m": {"yaw": 35.0, "fill": 0.66},
	# the milk can leans back so its label faces the camera
	"s": {"tilt": 52.0, "fill": 0.66, "height": 0.46}, "u": {"height": 0.43}, "p": {"height": 0.4},
}
## the larger side of the piece (the inside is 0.71), and how tall it may stand above the crate floor
const CRATE_FILL := 0.62
const CRATE_MAX_HEIGHT := 0.34
const CRATE_FLOOR := 0.952
## the front wall hides a strip of floor, so pieces sit a little back
const CRATE_BACK := -0.025

## vessel of each stack station -> [vessel, where each one sits on the tray]
const STACKS: Dictionary = {
	"B": ["bowl", [Vector3(0, 0, 0), Vector3(0, 0.075, 0), Vector3(0, 0.15, 0), Vector3(0, 0.225, 0)]],
	"D": ["plate", [Vector3(0, 0, 0), Vector3(0, 0.056, 0), Vector3(0, 0.112, 0), Vector3(0, 0.168, 0),
		Vector3(0, 0.224, 0)]],
	"L": ["cup", [Vector3(-0.155, 0, -0.155), Vector3(0.155, 0, -0.155), Vector3(-0.155, 0, 0.155),
		Vector3(0.155, 0, 0.155)]],
}

## height of the Top marker (where a held object sits; on B, D, L the top of the stack)
const TOP_Y: Dictionary = {
	"S": 1.06, "E": 1.14, "A": 1.0, "J": 1.2, "Y": 1.2, "N": 1.2, "Q": 1.34, "O": 1.34, "I": 1.2, "Z": 1.2,
	# P sits just above the water of the pot, or the food would be submerged.
	"C": 0.96, "P": 1.21, "G": 1.175, "F": 1.34, "H": 1.34, "K": 0.93, "R": 0.945,
	"B": 1.37, "D": 1.24, "L": 1.36, "V": 0.945, "U": 0.925, "W": 0.86, "X": 0.95,
}

static var _glass: StandardMaterial3D


## `variant` picks a counter decoration for previews. In a level, a "T" station chooses its own
## from its tile (StationArt.variant_for), so callers normally leave it out.
static func make(code: String, variant: int = -1) -> Node3D:
	var root := StationArt.new()
	root.name = "Station_%s" % (code if code != "#" else "block")
	var crate: bool = CRATES.has(code)
	var model_name: String = CRATES[code][0] if crate else CODES.get(code, "table")
	var model: Node3D = ArtLib.model("stations/%s" % model_name)
	root.add_child(model)
	var glass: Node3D = ArtLib.find(model, "Glass")
	if glass != null:
		for mi: MeshInstance3D in ArtLib.meshes(glass):
			mi.material_override = _glass_material()
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if crate:
		root.add_child(_contents(code))
	elif STACKS.has(code):
		root.add_child(_stack(code))
	var top := Marker3D.new()
	top.name = "Top"
	top.position.y = TOP_Y.get(code, 0.9)
	root.add_child(top)
	match code:
		"P":
			root.setup(model, Vector3(0, 1.3, 0))
		"F", "Q", "O":
			root.setup(model, Vector3(0, 1.45, 0))
		"S":
			root.setup(model, Vector3(0, 1.3, -0.1), Color(0.86, 0.84, 0.8))
		"E":
			root.setup(model, Vector3(0, 1.2, 0), Color.WHITE, true)
		"H":
			root.setup(model, Vector3(0, 1.45, 0), Color(1.0, 0.86, 0.8))
		"G":
			root.setup(model, Vector3(0, 1.3, 0), Color(0.75, 0.72, 0.7))
		_:
			root.setup(model)
	# The broth pots never stop simmering.
	if code in ["F", "H", "Q", "O"]:
		root.set_active(true)
	if code == "T":
		root.counter = true
		root.decorate(variant)
	return root


## One big piece of the ingredient (a heap of cubes for ice), baked into one mesh.
static func _contents(code: String) -> Node3D:
	var merger := MeshMerger.new()
	if code == "i":
		var heap: Node3D = ArtLib.model("stations/ice_heap")
		merger.add(heap)
		heap.free()
		return merger.build("Contents")
	var piece: Node3D = Visuals.item(CRATES[code][1])
	var pose: Dictionary = CRATE_POSE.get(code, {})
	var turn := Basis(Vector3.RIGHT, deg_to_rad(-pose.get("tilt", 0.0))) * Basis(Vector3.UP, deg_to_rad(pose.get("yaw", 0.0)))
	var box: AABB = _bounds(piece, Transform3D(turn))
	var s: float = minf(float(pose.get("fill", CRATE_FILL)) / maxf(maxf(box.size.x, box.size.z), 0.05),
			float(pose.get("height", CRATE_MAX_HEIGHT)) / maxf(box.size.y, 0.01))
	var centre: Vector3 = box.get_center()
	var offset := Vector3(0, CRATE_FLOOR, CRATE_BACK) - s * Vector3(centre.x, box.position.y, centre.z)
	merger.add(piece, Transform3D(turn.scaled(Vector3.ONE * s), offset))
	piece.free()
	return merger.build("Contents")


## The very vessels a player picks up, piled or set out on the tray.
static func _stack(code: String) -> Node3D:
	var merger := MeshMerger.new()
	var vessel: Node3D = Visuals.dish(STACKS[code][0], [] as Array[String], false)
	for spot: Vector3 in STACKS[code][1]:
		merger.add(vessel, Transform3D(Basis.IDENTITY, spot + Vector3(0, 0.931, 0)))
	vessel.free()
	return merger.build("Contents")


## Exact bounds of the vertices under `node` once transformed (turned pieces need more than the AABB).
static func _bounds(node: Node, xform: Transform3D) -> AABB:
	var out := AABB()
	var first: bool = true
	var mi := node as MeshInstance3D
	if mi != null and mi.mesh != null:
		for k: int in mi.mesh.get_surface_count():
			for v: Vector3 in mi.mesh.surface_get_arrays(k)[Mesh.ARRAY_VERTEX] as PackedVector3Array:
				var p: Vector3 = xform * v
				out = AABB(p, Vector3.ZERO) if first else out.expand(p)
				first = false
	for c: Node in node.get_children():
		var n := c as Node3D
		var b: AABB = _bounds(c, xform * n.transform if n != null else xform)
		if b.size != Vector3.ZERO:
			out = b if out.size == Vector3.ZERO else out.merge(b)
	return out


static func _glass_material() -> StandardMaterial3D:
	if _glass == null:
		_glass = StandardMaterial3D.new()
		_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_glass.albedo_color = Color(0.78, 0.94, 0.98, 0.42)
		_glass.roughness = 0.05
		_glass.metallic_specular = 0.9
	return _glass
