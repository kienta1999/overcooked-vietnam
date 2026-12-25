extends "res://tests/soak.gd"


func test_four_bots_play_hoi_an() -> void:
	await play_whole_level("hoi_an", 4)
