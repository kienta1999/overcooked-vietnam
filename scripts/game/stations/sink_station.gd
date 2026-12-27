class_name SinkStation extends Station
## W: hold interact to wash. The clean vessel stays in the sink.

const WASH_SFX_EVERY: float = 0.5

var _wash_time: float = GameData.num("wash_time")
var _sfx_in: float = 0.0


func takes_throws() -> bool:
	return false


func can_accept(thing: RefCounted) -> bool:
	var dish: DishState = thing as DishState
	return dish != null and dish.dirty


func on_interact(_player: Player, delta: float) -> StringName:
	var dish: DishState = held as DishState
	if dish == null or not dish.dirty:
		return &""
	_sfx_in -= delta
	if _sfx_in <= 0.0:
		_sfx_in = WASH_SFX_EVERY
		session.sound(&"wash", position)
		session.effect(&"splash", position + Vector3(0, top_height() + 0.1, 0))
	dish.wash_progress = minf(dish.wash_progress + delta / _wash_time, 1.0)
	if dish.wash_progress >= 0.9999:
		dish.dirty = false
		dish.wash_progress = 0.0
		refresh()
		session.sound(&"wash_done", position)
	_show()
	return &"wash"


func progress() -> float:
	var dish: DishState = held as DishState
	if dish == null or not dish.dirty or dish.wash_progress <= 0.0:
		return -1.0
	return dish.wash_progress


func _held_changed() -> void:
	_sfx_in = 0.0
	_show()


func _show() -> void:
	_make_indicator().show_bar(progress(), WorldUI.WORK)


func can_burn() -> bool:
	return false
