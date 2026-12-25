extends GutTest
## Every shipped map must be playable.


func test_all_levels_are_valid() -> void:
	for id: String in LevelConfig.all_ids():
		var level: LevelConfig = LevelConfig.load_level(id)
		assert_eq(LevelValidator.validate(level), [] as Array[String], id)


func _broken(rows: Array) -> Array[String]:
	var level: LevelConfig = LevelConfig.load_level("pho_sang")
	level.layout = PackedStringArray(rows)
	return LevelValidator.validate(level)


func test_validator_catches_problems() -> void:
	var good: Array = Array(LevelConfig.load_level("pho_sang").layout)
	var uneven: Array = good.duplicate()
	uneven[1] = "T.........TT"
	assert_string_contains(str(_broken(uneven)), "width")
	var spawnless: Array = good.duplicate()
	spawnless[4] = "F.......4.T"
	spawnless[4] = "F.......4.T".replace("4", ".")
	assert_string_contains(str(_broken(spawnless)), "spawns")
	var walled: Array = good.duplicate()
	walled[0] = "#TabhTCCTX#"
	walled[1] = "TTTTTTTTTTT"
	assert_string_contains(str(_broken(walled)), "reached")
	var no_board: Array = good.duplicate()
	no_board[0] = "#TabhTTTTX#"
	assert_string_contains(str(_broken(no_board)), "cutting board")


func test_validator_wants_the_new_stations() -> void:
	# [level, station code removed, words expected in the problem]
	for case: Array in [["ha_noi", "A", "whisk"], ["ha_noi", "E", "heater for bot_gao"],
			["ha_noi", "S", "heater for thit_bam"], ["ha_noi", "N", "nuoc_cham"], ["ha_noi", "R", "cuon_nong"],
			["sai_gon", "J", "com_tam"], ["sai_gon", "O", "nuoc_hu_tieu"], ["da_nang", "Q", "nuoc_quang"],
			["da_nang", "I", "nuoc_dua"], ["hue", "Z", "tuong_dau"], ["hoi_an", "Y", "com_nghe"],
			["hoi_an", "C", "cutting board"]]:
		var level: LevelConfig = LevelConfig.load_level(case[0])
		var rows: Array = []
		for row: String in level.layout:
			rows.append(row.replace(case[1], "T"))
		level.layout = PackedStringArray(rows)
		assert_string_contains(str(LevelValidator.validate(level)), case[2])


func test_starts_are_checked() -> void:
	var level: LevelConfig = LevelConfig.load_level("pho_sang")
	level.starts = {"pho_khong": 10, "pho_bo_khong_rau": 45, "pho_bo": 90}
	assert_string_contains(str(LevelValidator.validate(level)), "nothing can be ordered")
	level.starts = {"bun_bo": 10}
	assert_string_contains(str(LevelValidator.validate(level)), "has no weight")
	level.starts = {"pho_bo": 500}
	assert_string_contains(str(LevelValidator.validate(level)), "outside")


func test_fuller_versions_weigh_at_least_as_much() -> void:
	var book: RecipeBook = RecipeBook.load_default()
	for id: String in LevelConfig.all_ids():
		var level: LevelConfig = LevelConfig.load_level(id)
		for a: String in level.weights:
			for b: String in level.weights:
				if book.recipe(a).family == book.recipe(b).family and int(book.recipe(a).tier) < int(book.recipe(b).tier):
					assert_lte(float(level.weights[a]), float(level.weights[b]), "%s: %s vs %s" % [id, a, b])
					assert_lte(level.start_of(a), level.start_of(b), "%s: %s joins before %s" % [id, a, b])
