extends "res://tests/soak.gd"


func test_one_bot_plays_hoi_an() -> void:
	await play_whole_level("hoi_an", 1)


func test_two_bots_play_hoi_an() -> void:
	await play_whole_level("hoi_an", 2)
