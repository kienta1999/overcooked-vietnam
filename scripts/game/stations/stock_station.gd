class_name StockStation extends Station
## Endless broth, rice or sauce, ladled straight into a vessel in hand.

var liquid: String = "nuoc_pho"


func takes_throws() -> bool:
	return false


func on_grab(player: Player) -> bool:
	var dish: DishState = player.held as DishState
	if dish == null or dish.dirty or not session.book.can_add(dish.vessel, dish.parts, liquid):
		return false
	dish.parts.append(liquid)
	player.refresh_held()
	session.sound(&"pour", position)
	session.effect(&"steam", position + Vector3(0, top_height() + 0.25, 0))
	return true
