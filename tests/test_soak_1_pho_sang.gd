extends "res://tests/soak.gd"


func test_four_bots_play_pho_sang() -> void:
	await play_whole_level("pho_sang", 4)
