class_name GameData extends RefCounted
## Read-only access to data/balance.json and data/items.json.

## Heater station code -> kind; the numbers are <kind>_time/_burn/_warn in balance.json.
const HEATERS: Dictionary = {"P": "boil", "G": "grill", "S": "fry", "E": "steam"}
## Endless stock station code -> the stateless part it gives.
const STOCKS: Dictionary = {
	"F": "nuoc_pho", "H": "nuoc_hue", "J": "com_tam", "Y": "com_nghe", "N": "nuoc_cham",
	"Q": "nuoc_quang", "O": "nuoc_hu_tieu", "I": "nuoc_dua", "Z": "tuong_dau",
}
## Preparation -> station code that does it.
const PREPS: Dictionary = {"chop": "C", "whisk": "A"}

static var _balance: Dictionary = {}
static var _items: Dictionary = {}


static func balance() -> Dictionary:
	if _balance.is_empty():
		_balance = (load("res://data/balance.json") as JSON).data
	return _balance


static func num(key: String) -> float:
	return float(balance()[key])


static func items() -> Dictionary:
	if _items.is_empty():
		_items = (load("res://data/items.json") as JSON).data
	return _items


static func can_chop(id: StringName) -> bool:
	return items().has(String(id)) and bool(items()[String(id)].chop)


## "chop", "whisk" or "" when the ingredient is never prepared.
static func prep_kind(id: StringName) -> String:
	if not can_chop(id):
		return ""
	return String(items()[String(id)].get("prep", "chop"))


static func heater_code(id: StringName) -> String:
	var found: Variant = HEATERS.find_key(heat_kind(id))
	return "" if found == null else String(found)


static func stock_code(part: String) -> String:
	var found: Variant = STOCKS.find_key(part)
	return "" if found == null else String(found)


## A heater kind such as "boil", or "" when the ingredient is never heated.
static func heat_kind(id: StringName) -> String:
	return String(items()[String(id)].heat) if items().has(String(id)) else ""


static func id_for_code(code: String) -> String:
	for id: String in items():
		if items()[id].code == code:
			return id
	return ""
