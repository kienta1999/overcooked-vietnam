class_name RecipeBook extends RefCounted
## Matching rules over data/recipes.json.

var recipes: Dictionary = {}


func _init(data: Dictionary = {}) -> void:
	recipes = data


static func load_default() -> RecipeBook:
	return RecipeBook.new((load("res://data/recipes.json") as JSON).data as Dictionary)


func recipe(id: String) -> Dictionary:
	return recipes.get(id, {})


func price(id: String) -> int:
	return int(recipe(id).get("price", 0))


func patience(id: String) -> float:
	return float(recipe(id).get("patience", 0))


func vessel_of(id: String) -> String:
	return String(recipe(id).get("vessel", ""))


func parts_of(id: String) -> Array[String]:
	var out: Array[String] = []
	out.assign(recipe(id).get("parts", []) as Array)
	return out


## True when the dish is made on the rolling mat.
func is_roll(id: String) -> bool:
	return vessel_of(id) == "roll"


## True when some recipe wants this ingredient, either as it is or after more work.
## Chopped never goes back, and heat only moves on from raw.
func is_useful(key: String) -> bool:
	var have: ItemState = ItemState.from_key(key)
	for id: String in recipes:
		for part: String in parts_of(id):
			var want: ItemState = ItemState.from_key(part)
			if want.id == have.id and (want.chopped or not have.chopped) \
					and (have.heat == ItemState.Heat.RAW or want.heat == have.heat):
				return true
	return false


## True when parts plus the new one still fit inside at least one recipe of this vessel.
func can_add(vessel: String, parts: Array[String], part: String) -> bool:
	if parts.has(part):
		return false
	for id: String in recipes:
		var r: Dictionary = recipes[id]
		if r.vessel != vessel:
			continue
		var wanted: Array = r.parts
		if not wanted.has(part):
			continue
		var fits: bool = true
		for p: String in parts:
			if not wanted.has(p):
				fits = false
				break
		if fits:
			return true
	return false


## Recipe id whose part set equals parts (any order), or "".
func match_recipe(vessel: String, parts: Array[String]) -> String:
	for id: String in recipes:
		var r: Dictionary = recipes[id]
		var wanted: Array = r.parts
		if r.vessel != vessel or wanted.size() != parts.size():
			continue
		var same: bool = true
		for p: String in wanted:
			if not parts.has(p):
				same = false
				break
		if same:
			return id
	return ""
