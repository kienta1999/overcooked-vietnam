class_name ArtLib extends RefCounted
## Shared loading, materials and static mesh merging for the world art.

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
