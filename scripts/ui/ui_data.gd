class_name UiData extends RefCounted
## Read-only game data the menus and HUD show: recipes, names and pictures.

static var _recipes: Dictionary = {}
static var _textures: Dictionary = {}
static var _items: Dictionary = {}


static func recipes() -> Dictionary:
	if _recipes.is_empty():
		_recipes = (load("res://data/recipes.json") as JSON).data
	return _recipes


static func recipe_parts(recipe_id: String) -> Array:
	return (recipes().get(recipe_id, {}) as Dictionary).get("parts", [])


## Like recipe_parts, but a prepared part such as the summer roll is replaced by what goes into it.
static func ticket_parts(recipe_id: String) -> Array:
	var out: Array = []
	for part: String in recipe_parts(recipe_id):
		# only rolls are unfolded: "com_tam" is both a recipe and an ingredient
		var rolled := str((recipes().get(part, {}) as Dictionary).get("vessel", "")) == "roll"
		out.append_array(recipe_parts(part) if rolled else [part])
	return out


## 1 for the simplest version of a dish, up to 3 for the full one.
static func tier(recipe_id: String) -> int:
	return int((recipes().get(recipe_id, {}) as Dictionary).get("tier", 1))


static func family(recipe_id: String) -> String:
	return str((recipes().get(recipe_id, {}) as Dictionary).get("family", recipe_id))


## One recipe per dish, the fullest of those given, in the order the dishes first appear.
static func family_dishes(recipe_ids: Array) -> Array:
	var best: Dictionary = {}
	for id: String in recipe_ids:
		var f := family(id)
		if not best.has(f) or tier(id) > tier(best[f]):
			best[f] = id
	return best.values()


## True for ingredients whose "chopped" state is made with the whisk.
static func is_whisked(part: String) -> bool:
	if _items.is_empty():
		_items = (load("res://data/items.json") as JSON).data
	return str((_items.get(part.get_slice(":", 0), {}) as Dictionary).get("prep", "")) == "whisk"


static func level_key(level_id: String) -> String:
	return "LEVEL_" + level_id.to_upper()


static func is_boss(level_id: String) -> bool:
	return ResourceLoader.exists("res://data/levels/%s.json" % level_id) \
		and not LevelConfig.load_level(level_id).boss.is_empty()


static func dish_key(recipe_id: String) -> String:
	return "DISH_" + recipe_id.to_upper()


static func ingredient_key(part: String) -> String:
	return "ING_" + part.get_slice(":", 0).to_upper()


static func money(amount: int) -> String:
	return "%dk" % amount


static func _texture(cache_key: String, fetch: Callable) -> Texture2D:
	if not _textures.has(cache_key):
		var tex: Texture2D = fetch.call()
		_textures[cache_key] = null if tex == null or tex is PlaceholderTexture2D or tex.get_width() == 0 else tex
	return _textures[cache_key]


static func _has_art(file: String) -> bool:
	return ResourceLoader.exists("res://assets/ui/icons/%s.png" % file)


static func draw_dish(ci: CanvasItem, center: Vector2, size: float, recipe_id: String) -> void:
	var tex: Texture2D = null
	if _has_art("dish_" + recipe_id):
		tex = _texture("dish " + recipe_id, Visuals.icon.bind(recipe_id))
	_picture(ci, center, size, tex, dish_key(recipe_id))


static func draw_part(ci: CanvasItem, center: Vector2, size: float, part: String) -> void:
	var tex: Texture2D = null
	var id := part.get_slice(":", 0)
	# asking for art that was never made would give another ingredient's picture
	if [part.replace(":", "_"), id + "_whole_raw", id + "_chopped_raw", id].any(_has_art):
		tex = _texture("part " + part, Visuals.part_icon.bind(part))
	_picture(ci, center, size, tex, ingredient_key(part))
	if part.contains(":chopped"):
		ci.draw_circle(center + Vector2(size, size) * 0.33, size * 0.17, UiStyle.PAPER, true, -1.0, true)
		var thin := maxf(1.5, size * 0.04)
		if is_whisked(part):
			# a little balloon whisk
			var tip := center + Vector2(size * 0.27, size * 0.38)
			var grip := center + Vector2(size * 0.41, size * 0.24)
			var side := (grip - tip).orthogonal() * 0.55
			var mid := tip.lerp(grip, 0.45)
			ci.draw_polyline(PackedVector2Array([grip, mid + side, tip, mid - side, grip]), UiStyle.INK, thin, true)
			ci.draw_line(tip, grip, UiStyle.INK, thin, true)
		else:
			var a := center + Vector2(size * 0.25, size * 0.41)
			ci.draw_line(a, a + Vector2(size * 0.17, -size * 0.17), UiStyle.INK, maxf(2.0, size * 0.07), true)


## The icon, or a lettered token when the art is not there yet.
static func _picture(ci: CanvasItem, center: Vector2, size: float, tex: Texture2D, name_key: String) -> void:
	if tex != null:
		ci.draw_texture_rect(tex, Rect2(center - Vector2(size, size) / 2.0, Vector2(size, size)), false)
		return
	var hue := float(absi(name_key.hash()) % 100) / 100.0
	ci.draw_circle(center, size * 0.46, Color.from_hsv(hue, 0.55, 0.85), true, -1.0, true)
	ci.draw_arc(center, size * 0.46, 0.0, TAU, 32, UiStyle.INK, maxf(2.0, size * 0.04), true)
	var words := String(TranslationServer.translate(name_key)).split(" ", false)
	var initials := ""
	for word: String in words.slice(0, 2):
		initials += word.left(1).to_upper()
	UiStyle.text(ci, center, initials, maxi(18, int(size * 0.4)), UiStyle.INK, UiStyle.heavy_font())
