class_name MeshMerger extends RefCounted
## Bakes many static models into one mesh per material to keep draw calls low.

var _buckets: Dictionary = {}


## Adds every MeshInstance3D under root (root's own transform included) placed by xform.
func add(root: Node3D, xform: Transform3D = Transform3D.IDENTITY) -> void:
	_walk(root, xform * root.transform)


func _walk(node: Node, xform: Transform3D) -> void:
	var mi := node as MeshInstance3D
	if mi != null and mi.mesh != null:
		for s: int in mi.mesh.get_surface_count():
			var mat: Material = mi.material_override
			if mat == null:
				mat = mi.get_surface_override_material(s)
			if mat == null:
				mat = mi.mesh.surface_get_material(s)
			add_arrays(mi.mesh.surface_get_arrays(s), xform, mat)
	for c: Node in node.get_children():
		var n := c as Node3D
		_walk(c, xform * n.transform if n != null else xform)


func add_arrays(arrays: Array, xform: Transform3D, mat: Material) -> void:
	if not _buckets.has(mat):
		_buckets[mat] = {
			"v": PackedVector3Array(), "n": PackedVector3Array(), "c": PackedColorArray(),
			"u": PackedVector2Array(), "i": PackedInt32Array(),
		}
	var b: Dictionary = _buckets[mat]
	var v: PackedVector3Array = b.v
	var n: PackedVector3Array = b.n
	var c: PackedColorArray = b.c
	var u: PackedVector2Array = b.u
	var i: PackedInt32Array = b.i
	var src_v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var base: int = v.size()
	var count: int = src_v.size()
	v.append_array(xform * src_v)
	var basis: Basis = xform.basis.inverse().transposed()
	var src_n: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	for k: int in count:
		n.append((basis * src_n[k]).normalized())
	if arrays[Mesh.ARRAY_COLOR] != null:
		c.append_array(arrays[Mesh.ARRAY_COLOR] as PackedColorArray)
	else:
		for k: int in count:
			c.append(Color.WHITE)
	if arrays[Mesh.ARRAY_TEX_UV] != null:
		u.append_array(arrays[Mesh.ARRAY_TEX_UV] as PackedVector2Array)
	else:
		for k: int in count:
			u.append(Vector2.ZERO)
	var flip: bool = xform.basis.determinant() < 0.0
	var src_i: Variant = arrays[Mesh.ARRAY_INDEX]
	var indices: PackedInt32Array = src_i if src_i != null else PackedInt32Array(range(count))
	for k: int in range(0, indices.size(), 3):
		i.append(base + indices[k])
		i.append(base + indices[k + (2 if flip else 1)])
		i.append(base + indices[k + (1 if flip else 2)])
	b.v = v
	b.n = n
	b.c = c
	b.u = u
	b.i = i


## Returns a node with one MeshInstance3D per material.
func build(node_name: String, shadows: bool = true) -> Node3D:
	var out := Node3D.new()
	out.name = node_name
	for mat: Variant in _buckets:
		var b: Dictionary = _buckets[mat]
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = b.v
		arrays[Mesh.ARRAY_NORMAL] = b.n
		arrays[Mesh.ARRAY_COLOR] = b.c
		arrays[Mesh.ARRAY_TEX_UV] = b.u
		arrays[Mesh.ARRAY_INDEX] = b.i
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = mat as Material
		if not shadows:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		out.add_child(mi)
	return out
