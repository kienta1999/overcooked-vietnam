extends "res://tests/soak.gd"


func test_four_bots_play_ha_noi() -> void:
	await play_whole_level("ha_noi", 4)
