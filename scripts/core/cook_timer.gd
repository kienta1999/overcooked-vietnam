class_name CookTimer extends RefCounted
## Advances one item on a heater: raw to cooked, then cooked to burnt.
## Progress lives on the item, so lifting it off and putting it back keeps it.

signal cooked
signal burnt

const EPS: float = 0.0001

var item: ItemState
var cook_time: float
var burn_time: float
var warn_time: float


func _init(p_item: ItemState, p_cook: float, p_burn: float, p_warn: float) -> void:
	item = p_item
	cook_time = p_cook
	burn_time = p_burn
	warn_time = p_warn


## Timer for "boil" or "grill" with the numbers from balance.json.
static func for_kind(p_item: ItemState, kind: String) -> CookTimer:
	return CookTimer.new(p_item, GameData.num(kind + "_time"), GameData.num(kind + "_burn"), GameData.num(kind + "_warn"))


func tick(delta: float) -> void:
	match item.heat:
		ItemState.Heat.RAW:
			item.cook_elapsed += delta
			if item.cook_elapsed >= cook_time - EPS:
				item.heat = ItemState.Heat.COOKED
				cooked.emit()
		ItemState.Heat.COOKED:
			item.burn_elapsed += delta
			if item.burn_elapsed >= burn_time - EPS:
				item.heat = ItemState.Heat.BURNT
				burnt.emit()


func progress() -> float:
	match item.heat:
		ItemState.Heat.RAW:
			return clampf(item.cook_elapsed / cook_time, 0.0, 1.0)
		ItemState.Heat.COOKED:
			return clampf(item.burn_elapsed / burn_time, 0.0, 1.0)
	return -1.0


func is_warning() -> bool:
	return item.heat == ItemState.Heat.COOKED and item.burn_elapsed >= burn_time - warn_time - EPS
