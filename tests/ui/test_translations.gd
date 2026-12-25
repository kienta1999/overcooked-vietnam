extends "res://tests/ui/ui_test.gd"

const CSV := "res://data/i18n/strings.csv"


func _rows() -> Dictionary:
	var rows := {}
	var f := FileAccess.open(CSV, FileAccess.READ)
	f.get_csv_line()
	while not f.eof_reached():
		var line := f.get_csv_line()
		if line.size() >= 1 and not line[0].is_empty():
			rows[line[0]] = line
	return rows


func test_every_row_has_both_languages() -> void:
	var rows := _rows()
	for k: String in rows:
		var line: PackedStringArray = rows[k]
		assert_true(line.size() == 3 and not line[1].is_empty() and not line[2].is_empty(), k)
		assert_eq(line[1].count("%"), line[2].count("%"), k + " placeholders")


func test_every_key_used_in_code_exists() -> void:
	var rows := _rows()
	var pattern := RegEx.create_from_string("\"([A-Z][A-Z0-9]*_[A-Z0-9_]*[A-Z0-9])\"")
	var used := 0
	for dir: String in ["res://scripts/ui", "res://scripts/autoload"]:
		for file: String in DirAccess.get_files_at(dir):
			if not file.ends_with(".gd"):
				continue
			for m: RegExMatch in pattern.search_all(FileAccess.get_file_as_string(dir + "/" + file)):
				used += 1
				assert_true(rows.has(m.get_string(1)), "%s (%s)" % [m.get_string(1), file])
	assert_gt(used, 80)


func test_data_driven_keys_exist() -> void:
	var rows := _rows()
	for id: String in LevelConfig.all_ids():
		assert_true(rows.has(UiData.level_key(id)), id)
	for id: String in UiData.recipes():
		if UiData.recipes()[id].vessel != "roll":
			assert_true(rows.has(UiData.dish_key(id)), id)
		for part: String in UiData.recipe_parts(id):
			assert_true(rows.has(UiData.ingredient_key(part)), part)
	for id: String in (load("res://data/items.json") as JSON).data:
		assert_true(rows.has(UiData.ingredient_key(id)), id)
	for id: String in LevelConfig.all_ids():
		for recipe: String in LevelConfig.load_level(id).weights:
			assert_true(rows.has(UiData.dish_key(recipe)), recipe)
	for i in [1, 2, 3]:
		assert_true(rows.has("TIP_%d" % i))
	for i in [1, 2, 3, 4]:
		assert_true(rows.has("HOWTO_%d" % i))


func test_loaded_translations_match_the_csv() -> void:
	var rows := _rows()
	for locale: String in ["vi", "en"]:
		TranslationServer.set_locale(locale)
		for k: String in rows:
			assert_eq(String(TranslationServer.translate(k)), rows[k][1 if locale == "vi" else 2], k)


func test_fonts_have_vietnamese_glyphs() -> void:
	var letters := ""
	for k: String in _rows():
		letters += _rows()[k][1]
	letters += "ẮẰẲẴẶẤẦẨẪẬĐỆỘỢỰỸỳỵỷỹắằẳẵặ"
	for font: Font in [UiStyle.body_font(), UiStyle.soft_font(), UiStyle.heavy_font(), UiStyle.title_font()]:
		var missing := ""
		for ch: String in letters:
			if not font.has_char(ch.unicode_at(0)) and not missing.contains(ch):
				missing += ch
		assert_eq(missing, "", font.resource_path)


func test_every_contract_sfx_exists() -> void:
	for n: String in ["chop", "chop_done", "boil", "sizzle", "cook_done", "burn_warning", "burnt", "grab", "place",
			"deny", "trash", "pour", "wash", "wash_done", "roll_done", "drip_done", "serve", "order_new",
			"order_expired", "dash", "bump", "countdown", "go", "time_low", "finish", "star", "ui_move", "ui_ok",
			"ui_back", "thunder", "whisk"]:
		assert_gt(AudioManager.variants(n).size(), 0, n)
	for n: String in ["chop", "whisk", "grab", "place", "dash", "serve"]:
		assert_eq(AudioManager.variants(n).size(), 3, n)
	for track: String in ["menu", "day", "night"]:
		assert_true(ResourceLoader.exists("res://assets/audio/music/%s.ogg" % track), track)
