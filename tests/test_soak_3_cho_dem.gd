extends "res://tests/soak.gd"


func test_four_bots_play_cho_dem() -> void:
	await play_whole_level("cho_dem", 4)
