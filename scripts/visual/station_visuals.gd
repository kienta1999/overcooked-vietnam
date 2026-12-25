class_name StationVisuals extends RefCounted
## Builds the station for a layout character. Front is +Z, counter top at 0.9 m.

const CODES: Dictionary = {
	"T": "table", "C": "chop", "P": "boil", "G": "grill", "F": "broth_pho", "H": "broth_hue",
	"K": "coffee", "R": "roll", "B": "bowls", "D": "plates", "L": "glasses", "V": "serve",
	"U": "return", "W": "sink", "X": "trash", "#": "planter",
}

## ingredient crate code -> [container model, part key shown, piece count]
const CRATES: Dictionary = {
	"a": ["crate_basket", "banh_pho:whole:raw", 3], "b": ["crate_tub", "thit_bo:whole:raw", 3],
	"h": ["crate_basket", "hanh:whole:raw", 4], "n": ["crate_basket", "bun:whole:raw", 3],
	"g": ["crate_tub", "gio_heo:whole:raw", 3], "c": ["crate_tub", "cha:whole:raw", 3],
	"m": ["crate_basket", "banh_mi:whole:raw", 3], "p": ["crate_wood", "pate:whole:raw", 4],
	"d": ["crate_wood", "dua_leo:whole:raw", 4], "r": ["crate_basket", "rau:whole:raw", 4],
	"t": ["crate_wood", "banh_trang:whole:raw", 3], "o": ["crate_tub", "tom:whole:raw", 4],
	"s": ["crate_wood", "sua_dac:whole:raw", 4], "i": ["crate_tub", "da:whole:raw", 4],
}

## height of the Top marker (where a held object sits)
const TOP_Y: Dictionary = {
	"C": 0.96, "P": 1.12, "G": 1.175, "F": 1.34, "H": 1.34, "K": 0.93, "R": 0.945,
	"B": 1.24, "D": 1.2, "L": 1.2, "V": 0.945, "U": 0.925, "W": 0.86, "X": 0.95,
}

static var _glass: StandardMaterial3D


static func make(code: String) -> Node3D:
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
		root.add_child(_contents(CRATES[code][1], CRATES[code][2]))
	var top := Marker3D.new()
	top.name = "Top"
	top.position.y = TOP_Y.get(code, 0.9)
	root.add_child(top)
	match code:
		"P":
			root.setup(model, Vector3(0, 1.3, 0))
		"F":
			root.setup(model, Vector3(0, 1.45, 0))
		"H":
			root.setup(model, Vector3(0, 1.45, 0), Color(1.0, 0.86, 0.8))
		"G":
			root.setup(model, Vector3(0, 1.3, 0), Color(0.75, 0.72, 0.7))
		_:
			root.setup(model)
	# The broth pots never stop simmering.
	if code == "F" or code == "H":
		root.set_active(true)
	return root


## A few pieces of the ingredient, scaled to fit the container and baked into one mesh.
static func _contents(key: String, count: int) -> Node3D:
	var merger := MeshMerger.new()
	var spots: Array[Vector3] = [
		Vector3(-0.17, 0, -0.13), Vector3(0.17, 0, -0.08), Vector3(-0.03, 0, 0.17), Vector3(0.05, 0.09, -0.02),
	]
	if count == 4:
		spots = [Vector3(-0.17, 0, -0.16), Vector3(0.17, 0, -0.16), Vector3(-0.17, 0, 0.17), Vector3(0.17, 0, 0.17)]
	for i: int in count:
		var piece: Node3D = Visuals.item(key)
		var box: AABB = _bounds(piece, piece.transform)
		var s: float = 0.37 / maxf(maxf(box.size.x, box.size.z), 0.05)
		var yaw := Basis(Vector3.UP, i * 2.2 + 0.4).scaled(Vector3.ONE * s)
		var centre: Vector3 = box.get_center()
		var offset: Vector3 = spots[i] + Vector3(0, 1.01, 0) - yaw * Vector3(centre.x, box.position.y, centre.z)
		merger.add(piece, Transform3D(yaw, offset))
		piece.free()
	return merger.build("Contents")


static func _bounds(node: Node, xform: Transform3D) -> AABB:
	var out := AABB()
	var mi := node as MeshInstance3D
	if mi != null and mi.mesh != null:
		out = xform * mi.mesh.get_aabb()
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
