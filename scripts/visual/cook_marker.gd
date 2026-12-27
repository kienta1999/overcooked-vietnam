class_name CookMarker extends Node3D
## Shows which of two cooks one person is playing. Plain until the art is done.


func _init(color: Color) -> void:
	var cone := CylinderMesh.new()
	cone.top_radius = 0.16
	cone.bottom_radius = 0.0
	cone.height = 0.24
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	cone.material = mat
	var mi := MeshInstance3D.new()
	mi.mesh = cone
	mi.position.y = 2.1
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func pop() -> void:
	pass
