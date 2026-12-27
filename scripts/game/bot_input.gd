class_name BotInput extends PlayerInput
## A virtual pad. A brain (anything with think(delta)) writes move, interact_held and presses.

var brain: RefCounted


func _init() -> void:
	super(-2)


func _input(_event: InputEvent) -> void:
	pass


func update(delta: float) -> void:
	# Bots never play a duo, but tests drive one through this input.
	if parked:
		_rest()
		return
	if brain != null:
		brain.call(&"think", delta)
