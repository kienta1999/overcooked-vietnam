extends "res://tests/soak.gd"


func test_one_bot_plays_ha_noi() -> void:
	await play_whole_level("ha_noi", 1)


func test_two_bots_play_ha_noi() -> void:
	await play_whole_level("ha_noi", 2)
