class_name LevelConfig extends RefCounted
## Static description of one level, read from data/levels/<id>.json.

var id: String
var duration: float
var interval: float
var weights: Dictionary
## Recipe id -> second from which it may be ordered; absent = from the start.
var starts: Dictionary
var dishes: Dictionary
var events: Array
## The moving obstacle of the level (train, scooter or boat); empty = none.
var hazard: Dictionary
## The boss of the level: what it wants and how it attacks (see BossFight); empty = none.
var boss: Dictionary
var layout: PackedStringArray


static func all_ids() -> Array[String]:
	var ids: Array[String] = []
	ids.assign((load("res://data/levels/index.json") as JSON).data as Array)
	return ids


static func load_level(level_id: String) -> LevelConfig:
	var d: Dictionary = (load("res://data/levels/%s.json" % level_id) as JSON).data
	var c := LevelConfig.new()
	c.id = d.id
	c.duration = d.duration
	c.interval = d.interval
	c.weights = d.weights
	c.starts = d.get("starts", {})
	c.dishes = d.dishes
	c.events = d.events
	c.hazard = d.get("hazard", {})
	c.boss = d.get("boss", {})
	c.layout = PackedStringArray(d.layout as Array)
	return c


func start_of(recipe_id: String) -> float:
	return float(starts.get(recipe_id, 0.0))


## Where the boss sits, on the floor behind the kitchen: over the serving windows, clear of the
## order tickets in the top left corner.
func boss_seat() -> Vector3:
	return Vector3(tile_position(layout[0].find("V"), 0).x + 0.5, 0.0, -size().y / 2.0 - 1.7)


func size() -> Vector2i:
	return Vector2i(layout[0].length(), layout.size())


func tile_position(col: int, row: int) -> Vector3:
	return Vector3(col - (size().x - 1) / 2.0, 0.0, row - (size().y - 1) / 2.0)
