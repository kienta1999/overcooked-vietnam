class_name BoardStation extends Station
## C: hold interact to chop. Progress stays on the item.

const CHOP_SFX_EVERY: float = 0.35

var _sfx_in: float = 0.0
var _chop_time: float = GameData.num("chop_time")


func can_accept(thing: RefCounted) -> bool:
	var item: ItemState = thing as ItemState
	return item != null and GameData.can_chop(item.id) and not item.chopped


func on_interact(_player: Player, delta: float) -> StringName:
	var item: ItemState = held as ItemState
	if item == null or item.chopped:
		return &""
	_sfx_in -= delta
	if _sfx_in <= 0.0:
		_sfx_in = CHOP_SFX_EVERY
		session.sound(&"chop", position)
		session.effect(&"chop", position + Vector3(0, top_height() + 0.1, 0))
	item.chop_progress = minf(item.chop_progress + delta / _chop_time, 1.0)
	if item.chop_progress >= 0.9999:
		item.chopped = true
		refresh()
		session.sound(&"chop_done", position)
	_show()
	return &"chop"


func progress() -> float:
	var item: ItemState = held as ItemState
	if item == null or item.chopped or item.chop_progress <= 0.0:
		return -1.0
	return item.chop_progress


func _held_changed() -> void:
	_sfx_in = 0.0
	_show()


func _show() -> void:
	_make_indicator().show_bar(progress(), WorldUI.WORK)
