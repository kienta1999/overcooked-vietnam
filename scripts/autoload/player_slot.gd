class_name PlayerSlot extends RefCounted
## One seat at the table. device: joypad id, -1 = keyboard, -2 = bot.

## How many cooks there are to choose from.
const LOOKS: int = 8

var index: int
var device: int
var connected: bool = true
## The chosen cook, 0..LOOKS - 1. The shirt colour comes from the seat, not from here.
var look: int
## Look of the second cook when one person plays with two, else -1. Set by PlayerManager.
var partner: int = -1


func _init(p_index: int = 0, p_device: int = -1) -> void:
	index = p_index
	device = p_device
	look = p_index


## Colour seat of the second cook of whoever sits in `seat`: blue, or red for the blue seat.
static func partner_seat(seat: int) -> int:
	return 0 if seat == 1 else 1
