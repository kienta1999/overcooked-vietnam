extends "res://tests/soak.gd"


func test_one_bot_plays_sai_gon() -> void:
	await play_whole_level("sai_gon", 1)


func test_two_bots_play_sai_gon() -> void:
	await play_whole_level("sai_gon", 2)
