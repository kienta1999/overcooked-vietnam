class_name PhinStation extends Station
## K: drips coffee into a clean cup. Never burns, keeps running in a blackout.

var _drip_time: float = GameData.num("drip_time")
var _active: bool = false


func takes_throws() -> bool:
	return false


func can_accept(thing: RefCounted) -> bool:
	var dish: DishState = thing as DishState
	return dish != null and not dish.dirty and dish.vessel == "cup" and session.book.can_add("cup", dish.parts, "ca_phe")


func is_dripping() -> bool:
	return can_accept(held)


func tick(delta: float) -> void:
	var dripping: bool = is_dripping()
	if dripping != _active:
		_active = dripping
		if model.has_method(&"set_active"):
			model.call(&"set_active", dripping)
	if not dripping:
		return
	var dish: DishState = held as DishState
	dish.drip_progress = minf(dish.drip_progress + delta / _drip_time, 1.0)
	if dish.drip_progress >= 0.9999:
		dish.parts.append("ca_phe")
		refresh()
		session.sound(&"drip_done", position)
	_show()


func set_burning(on: bool) -> void:
	super(on)
	if on and _active:
		_active = false
		if model.has_method(&"set_active"):
			model.call(&"set_active", false)
	_show()


func progress() -> float:
	return (held as DishState).drip_progress if is_dripping() else -1.0


func _held_changed() -> void:
	_show()


func _show() -> void:
	_make_indicator().show_bar(progress(), WorldUI.WORK)
