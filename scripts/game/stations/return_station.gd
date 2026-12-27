class_name ReturnStation extends Station
## U: dirty vessels come back here and are taken one by one.

var waiting: Array[DishState] = []
var _label: Label3D = null


func push_dirty(vessel: String) -> void:
	var dish := DishState.new(vessel, true)
	if held == null:
		set_held(dish)
	else:
		waiting.append(dish)
		_update_label()
	session.sound(&"place", position)


func takes_throws() -> bool:
	return false


func on_grab(player: Player) -> bool:
	return player.held == null and take(player)


func _held_changed() -> void:
	if held == null and not waiting.is_empty():
		held = waiting.pop_front()
	_update_label()


func _update_label() -> void:
	if _label == null:
		_label = WorldUI.make_label()
		_label.position.y = top_height() + 0.55
		add_child(_label)
	_label.text = "" if waiting.is_empty() else "x%d" % (waiting.size() + 1)


func can_burn() -> bool:
	return false
