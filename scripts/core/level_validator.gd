class_name LevelValidator extends RefCounted
## Checks that a level layout can actually be played.

const FLOOR_CHARS: String = ".~=1234"
const STATION_CHARS: String = "TCPGSEAFHJYNQOIZKRBDLVUWXM"
const VESSEL_STACK: Dictionary = {"bowl": "B", "plate": "D", "cup": "L"}


static func is_floor(c: String) -> bool:
	return FLOOR_CHARS.contains(c)


## Water: no floor and no station, only an invisible wall.
const WATER_CHAR: String = "-"


## Returns human readable problems, empty when the level is fine.
static func validate(level: LevelConfig, book: RecipeBook = null) -> Array[String]:
	if book == null:
		book = RecipeBook.load_default()
	var errors: Array[String] = []
	if level.layout.is_empty():
		errors.append("empty layout")
		return errors
	var w: int = level.layout[0].length()
	var codes: Dictionary = {}
	var spawns: Dictionary = {}
	for row: int in level.layout.size():
		var line: String = level.layout[row]
		if line.length() != w:
			errors.append("row %d has width %d, expected %d" % [row, line.length(), w])
		for col: int in line.length():
			var c: String = line[col]
			if "1234".contains(c):
				if spawns.has(c):
					errors.append("spawn %s appears twice" % c)
				spawns[c] = Vector2i(col, row)
			elif STATION_CHARS.contains(c) or GameData.id_for_code(c) != "":
				codes[c] = true
			elif not (c == "." or c == "~" or c == "=" or c == "#" or c == WATER_CHAR):
				errors.append("unknown char '%s' at %d,%d" % [c, col, row])
	if "".join(level.layout).count("M") > 1:
		errors.append("more than one extinguisher stand 'M'")
	if spawns.size() != 4:
		errors.append("expected 4 spawns, found %d" % spawns.size())
	if not errors.is_empty():
		return errors
	_check_reachable(level, spawns, errors)
	_check_starts(level, errors)
	_check_hazard(level, errors)
	_check_needs(level, book, codes, errors)
	return errors


## Floor tiles reachable from a start tile (4-connected).
static func flood(level: LevelConfig, start: Vector2i) -> Dictionary:
	var seen: Dictionary = {start: true}
	var todo: Array[Vector2i] = [start]
	while not todo.is_empty():
		var t: Vector2i = todo.pop_back()
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var n: Vector2i = t + d
			if not seen.has(n) and is_floor(_char_at(level, n)):
				seen[n] = true
				todo.append(n)
	return seen


static func _char_at(level: LevelConfig, t: Vector2i) -> String:
	if t.y < 0 or t.y >= level.layout.size() or t.x < 0 or t.x >= level.layout[t.y].length():
		return "#"
	return level.layout[t.y][t.x]


static func _check_reachable(level: LevelConfig, spawns: Dictionary, errors: Array[String]) -> void:
	var seen: Dictionary = flood(level, spawns.values()[0] as Vector2i)
	for s: String in spawns:
		if not seen.has(spawns[s]):
			errors.append("spawn %s is cut off" % s)
	for row: int in level.layout.size():
		for col: int in level.layout[row].length():
			var c: String = level.layout[row][col]
			if is_floor(c) or c == "#" or c == WATER_CHAR:
				continue
			var ok: bool = false
			for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				if seen.has(Vector2i(col, row) + d):
					ok = true
			if not ok:
				errors.append("station '%s' at %d,%d cannot be reached" % [c, col, row])


## A train or scooter needs a lane; each boat row needs water with a bank on both sides.
static func _check_hazard(level: LevelConfig, errors: Array[String]) -> void:
	if level.hazard.is_empty():
		return
	var id: String = String(level.hazard.get("id", ""))
	match id:
		"train", "scooter":
			if not "".join(level.layout).contains("="):
				errors.append("%s without a lane '='" % id)
		"boat":
			for row: Variant in level.hazard.get("rows", []):
				var line: String = level.layout[int(row)]
				var left: int = line.find(WATER_CHAR)
				var right: int = line.rfind(WATER_CHAR)
				if left < 0 or not is_floor(_char_at(level, Vector2i(left - 1, int(row)))) \
						or not is_floor(_char_at(level, Vector2i(right + 1, int(row)))):
					errors.append("boat row %d needs water between two banks" % int(row))
		_:
			errors.append("unknown hazard '%s'" % id)


static func _check_starts(level: LevelConfig, errors: Array[String]) -> void:
	for id: String in level.starts:
		if not level.weights.has(id):
			errors.append("start for %s, which has no weight" % id)
		elif level.start_of(id) < 0.0 or level.start_of(id) >= level.duration:
			errors.append("start of %s is outside the level" % id)
	for id: String in level.weights:
		if level.start_of(id) <= 0.0:
			return
	errors.append("nothing can be ordered at the start")


static func _check_needs(level: LevelConfig, book: RecipeBook, codes: Dictionary, errors: Array[String]) -> void:
	var need: Dictionary = {"V": "serve window", "X": "trash", "T": "counter"}
	if not level.dishes.is_empty():
		need["U"] = "dirty return"
		need["W"] = "sink"
	for id: String in level.weights:
		if book.recipe(id).is_empty():
			errors.append("unknown recipe %s" % id)
			continue
		var vessel: String = book.vessel_of(id)
		need[VESSEL_STACK[vessel]] = "%s stack" % vessel
		if not level.dishes.is_empty() and int(level.dishes.get(vessel, 0)) <= 0:
			errors.append("no %s in dishes for %s" % [vessel, id])
		var parts: Array[String] = book.parts_of(id)
		for part: String in parts.duplicate():
			if book.is_roll(part):
				need["R"] = part
				parts.append_array(book.parts_of(part))
		for part: String in parts:
			if book.is_roll(part):
				continue
			if part == "ca_phe":
				need["K"] = part
				continue
			if GameData.stock_code(part) != "":
				need[GameData.stock_code(part)] = part
				continue
			var item: ItemState = ItemState.from_key(part)
			need[String(GameData.items()[String(item.id)].code)] = "crate %s" % item.id
			if item.chopped:
				var whisked: bool = GameData.prep_kind(item.id) == "whisk"
				need[GameData.PREPS[GameData.prep_kind(item.id)]] = "whisk stand" if whisked else "cutting board"
			if item.heat == ItemState.Heat.COOKED:
				need[GameData.heater_code(item.id)] = "heater for %s" % item.id
	for code: String in need:
		if not codes.has(code):
			errors.append("missing '%s' (%s)" % [code, need[code]])
