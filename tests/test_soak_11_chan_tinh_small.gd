extends "res://tests/soak.gd"


func test_one_bot_plays_chan_tinh() -> void:
	await play_whole_level("chan_tinh", 1)


func test_two_bots_play_chan_tinh() -> void:
	await play_whole_level("chan_tinh", 2)
