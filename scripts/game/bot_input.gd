class_name BotInput extends PlayerInput
## A virtual pad. A brain (anything with think(delta)) writes move, interact_held and presses.

var brain: RefCounted


func _init() -> void:
	super(-2)


func _input(_event: InputEvent) -> void:
	pass


func update(delta: float) -> void:
	if brain != null:
		brain.call(&"think", delta)
