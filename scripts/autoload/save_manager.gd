extends Node
## Stars, money and settings in user://save.json.

signal setting_changed(key: String, value: Variant)

const VERSION := 1

var path: String = "user://save.json"
var _levels: Dictionary = {}
var _settings: Dictionary = {}


func _ready() -> void:
	load_data()


## Reads the file. A missing or damaged file gives a clean save; a damaged one is kept as .bak.
func load_data() -> void:
	_levels = {}
	_settings = {}
	if not FileAccess.file_exists(path):
		return
	var json := JSON.new()
	var ok := json.parse(FileAccess.get_file_as_string(path)) == OK
	if not ok or not json.data is Dictionary:
		DirAccess.copy_absolute(path, path + ".bak")
		return
	var data: Dictionary = json.data
	var levels: Variant = data.get("levels", {})
	if levels is Dictionary:
		for id: Variant in levels as Dictionary:
			var entry: Variant = (levels as Dictionary)[id]
			if entry is Dictionary:
				_levels[str(id)] = {
					"stars": clampi(_int((entry as Dictionary).get("stars", 0)), 0, 3),
					"money": maxi(_int((entry as Dictionary).get("money", 0)), 0),
				}
	var settings: Variant = data.get("settings", {})
	if settings is Dictionary:
		_settings = settings


func save_data() -> void:
	var tmp := path + ".new"
	var file := FileAccess.open(tmp, FileAccess.WRITE)
	if file == null:
		push_warning("Cannot write save: %s" % path)
		return
	file.store_string(JSON.stringify({"version": VERSION, "levels": _levels, "settings": _settings}, "\t"))
	file.close()
	DirAccess.rename_absolute(tmp, path)


func _int(value: Variant) -> int:
	return int(value as float) if value is float or value is int else 0


func best_stars(level_id: String) -> int:
	return int((_levels.get(level_id, {}) as Dictionary).get("stars", 0))


func best_money(level_id: String) -> int:
	return int((_levels.get(level_id, {}) as Dictionary).get("money", 0))


func record(result: Dictionary) -> void:
	var id := str(result.get("level_id", ""))
	if id.is_empty():
		return
	_levels[id] = {
		"stars": maxi(best_stars(id), int(result.get("stars", 0))),
		"money": maxi(best_money(id), int(result.get("money", 0))),
	}
	save_data()


func is_unlocked(level_id: String) -> bool:
	var ids := LevelConfig.all_ids()
	var i := ids.find(level_id)
	if i <= 0 or bool(setting("unlock_all", false)):
		return i >= 0
	return best_stars(ids[i - 1]) >= 1


func setting(key: String, default: Variant) -> Variant:
	var value: Variant = _settings.get(key, default)
	# JSON turns every number into a float
	if default is int and value is float:
		return int(value as float)
	return value if typeof(value) == typeof(default) or default == null else default


func set_setting(key: String, value: Variant) -> void:
	_settings[key] = value
	save_data()
	setting_changed.emit(key, value)
