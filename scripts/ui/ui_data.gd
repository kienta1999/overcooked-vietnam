class_name UiData extends RefCounted
## Read-only game data the menus and HUD show: recipes, names and pictures.

static var _recipes: Dictionary = {}
static var _textures: Dictionary = {}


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
		var inner := recipe_parts(part)
		out.append_array(inner if not inner.is_empty() else [part])
	return out


static func level_key(level_id: String) -> String:
	return "LEVEL_" + level_id.to_upper()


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


static func draw_dish(ci: CanvasItem, center: Vector2, size: float, recipe_id: String) -> void:
	var tex := _texture("dish " + recipe_id, Visuals.icon.bind(recipe_id))
	_picture(ci, center, size, tex, dish_key(recipe_id))


static func draw_part(ci: CanvasItem, center: Vector2, size: float, part: String) -> void:
	var tex := _texture("part " + part, Visuals.part_icon.bind(part))
	_picture(ci, center, size, tex, ingredient_key(part))
	if part.contains(":chopped"):
		ci.draw_circle(center + Vector2(size, size) * 0.33, size * 0.17, UiStyle.PAPER, true, -1.0, true)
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
