extends Node
## STUB - owner: UI.
signal slot_joined(slot: PlayerSlot)
signal slot_left(slot: PlayerSlot)
signal slot_disconnected(slot: PlayerSlot)
signal slot_reconnected(slot: PlayerSlot)
var slots: Array[PlayerSlot] = [PlayerSlot.new(0, -1)]
func glyph_set(_device: int) -> String: return "kb"
func rumble(_device: int, _weak: float, _strong: float, _seconds: float) -> void: pass
