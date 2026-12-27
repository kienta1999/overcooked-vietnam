class_name ArtLib extends RefCounted
## Shared loading, materials and static mesh merging for the world art.

## Shirt and darker trim of the four seats: red, blue, yellow, green.
const SHIRTS: Array[Color] = [Color("e8453c"), Color("2f7de1"), Color("f7bd1f"), Color("3faa55")]
const SHIRTS_DARK: Array[Color] = [Color("b82f2c"), Color("1f5cb0"), Color("cf9410"), Color("2c8040")]
## The yellow apron of look 1 and the green one of look 2 are kept in the seat that goes with the
## look. In another seat they would read as that colour's shirt, so they turn cream and taupe.
const APRON_YELLOW := Color("ffd76a")
const APRON_YELLOW_AWAY := Color("fff3dc")
const APRON_GREEN := Color("4f8f5b")
const APRON_GREEN_AWAY := Color("7d6b66")

static var _scenes: Dictionary = {}
static var _mats: Dictionary = {}


static func material(glow: float = 1.5) -> ShaderMaterial:
	var key: String = "toon%.2f" % glow
	if not _mats.has(key):
		var m := ShaderMaterial.new()
		m.shader = load("res://assets/shaders/world_toon.gdshader") as Shader
		m.set_shader_parameter(&"glow", glow)
		_mats[key] = m
	return _mats[key]


## The world material with one seat's shirt colours, shared by every cook in that seat.
static func seat_material(seat: int) -> ShaderMaterial:
	var key: String = "seat%d" % seat
	if not _mats.has(key):
		var m := material().duplicate() as ShaderMaterial
		m.set_shader_parameter(&"seat_tint", 1.0)
		var colours: Dictionary = {
			&"shirt": SHIRTS[seat],
			&"shirt_dark": SHIRTS_DARK[seat],
			&"apron_yellow": APRON_YELLOW if seat == 1 else APRON_YELLOW_AWAY,
			&"apron_green": APRON_GREEN if seat == 2 else APRON_GREEN_AWAY,
		}
		for part: StringName in colours:
			var c: Color = colours[part]
			m.set_shader_parameter(part, Vector3(c.r, c.g, c.b))
		_mats[key] = m
	return _mats[key]


## Instance a generated model and put the shared material on every mesh.
static func model(path: String, mat: Material = null) -> Node3D:
	var full: String = "res://assets/models/%s.glb" % path
	if not _scenes.has(full):
		_scenes[full] = load(full) as PackedScene
	var n: Node3D = (_scenes[full] as PackedScene).instantiate()
	var use: Material = mat if mat != null else material()
	for mi: MeshInstance3D in meshes(n):
		mi.material_override = use
	return n


static func meshes(root: Node) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	if root is MeshInstance3D:
		out.append(root as MeshInstance3D)
	for c: Node in root.get_children():
		out.append_array(meshes(c))
	return out


static func find(root: Node, node_name: String) -> Node3D:
	return root.find_child(node_name, true, false) as Node3D
