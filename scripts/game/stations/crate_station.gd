class_name CrateStation extends Station
## Lower case letters: endless supply of one ingredient.

var item_id: StringName


func setup(p_session: GameSession, p_code: String, p_tile: Vector2i) -> void:
	super(p_session, p_code, p_tile)
	item_id = StringName(GameData.id_for_code(p_code))


func takes_throws() -> bool:
	return false


func on_grab(player: Player) -> bool:
	if player.held != null:
		return false
	player.set_held(ItemState.new(item_id))
	session.sound(&"grab", position)
	return true
