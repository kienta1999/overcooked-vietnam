class_name TrashStation extends Station
## X: throws an ingredient away, or empties a clean vessel.


func takes_item(_item: ItemState) -> bool:
	return true


func receive(_item: ItemState) -> void:
	_swallow()


func on_grab(player: Player) -> bool:
	if player.held is ItemState:
		player.set_held(null)
	elif player.held is DishState:
		var dish: DishState = player.held
		if dish.dirty or dish.is_empty():
			return false
		dish.parts.clear()
		dish.drip_progress = 0.0
		player.refresh_held()
	else:
		return false
	_swallow()
	return true


func _swallow() -> void:
	session.sound(&"trash", position)
	session.effect(&"poof", position + Vector3(0, top_height() + 0.1, 0))


func can_burn() -> bool:
	return false
