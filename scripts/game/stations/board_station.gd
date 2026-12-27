class_name BoardStation extends Station
## C chops, A whisks: hold interact. Progress stays on the item.

const CHOP_SFX_EVERY: float = 0.35

## "chop" or "whisk"; an ingredient only goes to the station of its own preparation.
var kind: String = "chop"
var _sfx_in: float = 0.0


func can_accept(thing: RefCounted) -> bool:
	var item: ItemState = thing as ItemState
	if item == null or item.chopped or GameData.prep_kind(item.id) != kind:
		return false
	return session.book.is_useful("%s:chopped:%s" % [item.id, ItemState.HEAT_NAMES[item.heat]])


func on_interact(_player: Player, delta: float) -> StringName:
	var item: ItemState = held as ItemState
	if item == null or item.chopped or item.heat == ItemState.Heat.BURNT:
		return &""
	_sfx_in -= delta
	if _sfx_in <= 0.0:
		_sfx_in = CHOP_SFX_EVERY
		session.sound(StringName(kind), position)
		if kind == "chop":
			session.effect(&"chop", position + Vector3(0, top_height() + 0.1, 0))
	item.chop_progress = minf(item.chop_progress + delta / GameData.num(kind + "_time"), 1.0)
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
