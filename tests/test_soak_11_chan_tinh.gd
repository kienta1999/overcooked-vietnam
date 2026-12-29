extends "res://tests/soak.gd"


func test_four_bots_play_chan_tinh() -> void:
	await play_whole_level("chan_tinh", 4)
