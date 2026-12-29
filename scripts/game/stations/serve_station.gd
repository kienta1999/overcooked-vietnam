class_name ServeStation extends Station
## V: pays for a finished dish that somebody ordered.


func takes_throws() -> bool:
	return false


func on_grab(player: Player) -> bool:
	var dish: DishState = player.held as DishState
	if dish == null or dish.dirty:
		return false
	var recipe_id: String = session.book.match_recipe(dish.vessel, dish.parts)
	if recipe_id == "" or not session.queue.try_serve(recipe_id):
		return false
	player.set_held(null)
	if session.boss != null:
		session.boss.swallow(dish, position + Vector3(0, top_height() + 0.1, 0))
	session.dish_served(dish.vessel)
	session.sound(&"serve", position)
	session.effect(&"coins", position + Vector3(0, top_height() + 0.3, 0))
	return true


func can_burn() -> bool:
	return false
