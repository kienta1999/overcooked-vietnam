extends "res://tests/soak.gd"


func test_four_bots_play_mua_mua() -> void:
	await play_whole_level("mua_mua", 4)
