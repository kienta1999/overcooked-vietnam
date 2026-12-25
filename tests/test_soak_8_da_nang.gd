extends "res://tests/soak.gd"


func test_four_bots_play_da_nang() -> void:
	await play_whole_level("da_nang", 4)
