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
	c.layout = PackedStringArray(d.layout as Array)
	return c


func start_of(recipe_id: String) -> float:
	return float(starts.get(recipe_id, 0.0))


func size() -> Vector2i:
	return Vector2i(layout[0].length(), layout.size())


func tile_position(col: int, row: int) -> Vector3:
	return Vector3(col - (size().x - 1) / 2.0, 0.0, row - (size().y - 1) / 2.0)
