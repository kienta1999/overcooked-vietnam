extends "res://tests/soak.gd"


func test_four_bots_play_sai_gon() -> void:
	await play_whole_level("sai_gon", 4)
