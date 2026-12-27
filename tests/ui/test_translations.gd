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


func test_every_row_has_every_language() -> void:
	var rows := _rows()
	for k: String in rows:
		var line: PackedStringArray = rows[k]
		assert_eq(line.size(), UiLanguage.CODES.size() + 1, k)
		for i in range(1, line.size()):
			assert_false(line[i].is_empty(), k)
			assert_eq(line[i].count("%"), line[1].count("%"), k + " placeholders")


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
	for id: String in UiDishGuide.dishes():
		var family := UiData.family(id).to_upper()
		assert_true(rows.has("FAMILY_" + family) and rows.has("ABOUT_" + family), family)
	for code_key: String in UiLanguage.name_keys():
		assert_true(rows.has(code_key), code_key)
	for i: int in range(1, UiLoading.TIPS + 1):
		assert_true(rows.has("TIP_%d" % i), "TIP_%d" % i)
	for i in [1, 2, 3, 4]:
		assert_true(rows.has("HOWTO_%d" % i))
	for i in PlayerSlot.LOOKS:
		assert_true(rows.has("CHEF_%d" % i), "CHEF_%d" % i)


func test_loaded_translations_match_the_csv() -> void:
	var rows := _rows()
	for i in UiLanguage.CODES.size():
		TranslationServer.set_locale(UiLanguage.CODES[i])
		for k: String in rows:
			assert_eq(String(TranslationServer.translate(k)), rows[k][i + 1], k)


func test_no_key_appears_twice() -> void:
	var seen := {}
	var f := FileAccess.open(CSV, FileAccess.READ)
	while not f.eof_reached():
		var key := f.get_csv_line()[0]
		assert_false(key != "" and seen.has(key), key)
		seen[key] = true


## Fails when strings.csv got new characters: run tools/fonts/subset.py.
func test_fonts_have_every_character_of_every_language() -> void:
	var rows := _rows()
	for i in UiLanguage.CODES.size():
		UiStyle.use_language(UiLanguage.CODES[i])
		for font: Font in [UiStyle.body_font(), UiStyle.soft_font(), UiStyle.heavy_font(), UiStyle.title_font()]:
			var chain: Array[Font] = [font]
			chain.append_array(font.fallbacks)
			var missing := ""
			for k: String in rows:
				for ch: String in rows[k][i + 1]:
					var known := chain.any(func(one: Font) -> bool: return one.has_char(ch.unicode_at(0)))
					if not known and not missing.contains(ch):
						missing += ch
			assert_eq(missing, "", UiLanguage.CODES[i])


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
			"ui_back", "thunder", "whisk", "combo_up", "combo_lost", "switch"]:
		assert_gt(AudioManager.variants(n).size(), 0, n)
	for n: String in ["chop", "whisk", "grab", "place", "dash", "serve"]:
		assert_eq(AudioManager.variants(n).size(), 3, n)
	for track: String in ["menu", "day", "night"]:
		assert_true(ResourceLoader.exists("res://assets/audio/music/%s.ogg" % track), track)


func test_fire_sounds_exist() -> void:
	var variants := {"fire_start": 2, "fire_loop": 3, "spray": 3, "fire_out": 2}
	for n: String in variants:
		assert_eq(AudioManager.variants(n).size(), variants[n], n)


func test_first_launch_follows_the_system_language() -> void:
	for code: String in UiLanguage.CODES:
		assert_eq(UiLanguage.default_for(code), code)
	for other: String in ["en", "fr", "de", ""]:
		assert_eq(UiLanguage.default_for(other), "en", other)
	UiLanguage.system_language = "de"
	assert_eq(UiLanguage.current(), "en")
	UiSettings.apply_all(get_tree())
	assert_eq(TranslationServer.get_locale(), "en")
	var screen := add_child_autofree(UiSettingsScreen.new()) as UiSettingsScreen
	var row := screen.items[6] as UiOptionRow
	assert_eq(row.label_key, "SET_LANGUAGE")
	assert_eq(row.value(), "en", "the row shows the same language")


func test_a_saved_language_beats_the_system() -> void:
	UiLanguage.system_language = "en"
	SaveManager.set_setting("language", "vi")
	assert_eq(UiLanguage.current(), "vi")
	SaveManager.set_setting("language", "xx")
	assert_eq(UiLanguage.current(), "en", "an unknown saved code is ignored")


func test_dish_guide_opens_from_how_to() -> void:
	Game.goto_menu()
	await wait_screen(&"menu")
	Game.screen.call("_open_howto")
	await frames()
	await pad(JOY_BUTTON_DPAD_RIGHT)
	await pad(JOY_BUTTON_A)
	assert_eq(Game.screen.find_children("*", "UiDishGuide", true, false).size(), 1)
	await pad(JOY_BUTTON_B)
	assert_eq(Game.screen.find_children("*", "UiDishGuide", true, false).size(), 0)
	await pad(JOY_BUTTON_B)
	assert_eq(focused_text(), "MENU_PLAY")
