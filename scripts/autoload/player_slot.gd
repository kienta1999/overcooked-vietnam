class_name PlayerSlot extends RefCounted
## One seat at the table. device: joypad id, -1 = keyboard, -2 = bot.

var index: int
var device: int
var connected: bool = true


func _init(p_index: int = 0, p_device: int = -1) -> void:
	index = p_index
	device = p_device
