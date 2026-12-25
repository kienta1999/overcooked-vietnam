class_name LooseItem extends Node3D
## A thrown ingredient lying on the floor. The cook about to pick it up marks it.

var item: ItemState
var visual: Node3D


func setup(p_item: ItemState, at: Vector3) -> void:
	item = p_item
	position = Vector3(at.x, 0.0, at.z)
	visual = Station.make_visual(item)
	add_child(visual)
