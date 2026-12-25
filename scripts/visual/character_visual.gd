class_name CharacterVisual extends Node3D
## STUB - owner: ART.
var hand: Marker3D
func _init() -> void:
	var m := MeshInstance3D.new()
	var c := CapsuleMesh.new()
	c.radius = 0.35
	c.height = 1.4
	m.mesh = c
	m.position.y = 0.7
	add_child(m)
	hand = Marker3D.new()
	hand.position = Vector3(0, 0.8, 0.5)
	add_child(hand)
func set_motion(_speed01: float) -> void: pass
func set_action(_a: StringName) -> void: pass
func set_carrying(_on: bool) -> void: pass
func play_dash() -> void: pass
func cheer() -> void: pass
