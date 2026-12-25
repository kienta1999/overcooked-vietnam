class_name GameData extends RefCounted
## Read-only access to data/balance.json and data/items.json.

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


## "boil", "grill" or "" when the ingredient is never heated.
static func heat_kind(id: StringName) -> String:
	return String(items()[String(id)].heat) if items().has(String(id)) else ""


static func id_for_code(code: String) -> String:
	for id: String in items():
		if items()[id].code == code:
			return id
	return ""
