extends "res://tests/soak.gd"


func test_four_bots_play_hue() -> void:
	await play_whole_level("hue", 4)
