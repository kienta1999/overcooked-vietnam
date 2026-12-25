extends "res://tests/soak.gd"


func test_four_bots_play_pho_den_long() -> void:
	await play_whole_level("pho_den_long", 4)
