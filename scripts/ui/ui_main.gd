extends Node
## Entry scene: hands over to the title screen.


func _ready() -> void:
	Game.goto_menu.call_deferred()
