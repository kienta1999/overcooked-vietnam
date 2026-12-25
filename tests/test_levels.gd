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
