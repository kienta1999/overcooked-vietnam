extends "res://tests/ui/ui_test.gd"


func test_round_trip() -> void:
	SaveManager.record({"level_id": "pho_sang", "stars": 2, "money": 220})
	SaveManager.set_setting("music", 3)
	SaveManager.set_setting("language", "en")
	SaveManager.set_setting("fullscreen", true)
	SaveManager.load_data()
	assert_eq(SaveManager.best_stars("pho_sang"), 2)
	assert_eq(SaveManager.best_money("pho_sang"), 220)
	assert_eq(SaveManager.setting("music", 7), 3)
	assert_eq(SaveManager.setting("language", "vi"), "en")
	assert_eq(SaveManager.setting("fullscreen", false), true)


func test_record_keeps_the_best() -> void:
	SaveManager.record({"level_id": "cho_dem", "stars": 3, "money": 400})
	SaveManager.record({"level_id": "cho_dem", "stars": 1, "money": 90})
	assert_eq(SaveManager.best_stars("cho_dem"), 3)
	assert_eq(SaveManager.best_money("cho_dem"), 400)


func test_unlocking() -> void:
	assert_true(SaveManager.is_unlocked("pho_sang"))
	assert_false(SaveManager.is_unlocked("xe_banh_mi"))
	SaveManager.record({"level_id": "pho_sang", "stars": 1, "money": 130})
	assert_true(SaveManager.is_unlocked("xe_banh_mi"))
	assert_false(SaveManager.is_unlocked("cho_dem"))
	SaveManager.set_setting("unlock_all", true)
	assert_true(SaveManager.is_unlocked("mua_mua"))


func test_corrupt_file_gives_clean_save_and_backup() -> void:
	for junk: String in ["{not json", "[1,2,3]", "", "{\"levels\": 5, \"settings\": \"x\"}",
			"{\"levels\": {\"pho_sang\": {\"stars\": \"many\"}}}"]:
		var f := FileAccess.open(SAVE, FileAccess.WRITE)
		f.store_string(junk)
		f.close()
		SaveManager.load_data()
		assert_eq(SaveManager.best_stars("pho_sang"), 0, junk)
		assert_eq(SaveManager.setting("music", 7), 7, junk)
	assert_true(FileAccess.file_exists(SAVE + ".bak"))


func test_wrong_setting_type_falls_back() -> void:
	SaveManager.set_setting("vsync", "yes")
	assert_eq(SaveManager.setting("vsync", true), true)
