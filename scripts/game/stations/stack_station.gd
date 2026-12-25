class_name StackStation extends Station
## B, D, L: a pile of clean vessels. Stock is shared by all piles of the same kind,
## and endless on levels without washing.

var vessel: String = "bowl"
var _label: Label3D = null


func setup(p_session: GameSession, p_code: String, p_tile: Vector2i) -> void:
	super(p_session, p_code, p_tile)
	vessel = {"B": "bowl", "D": "plate", "L": "cup"}[p_code]


func takes_throws() -> bool:
	return false


func on_grab(player: Player) -> bool:
	if player.held != null or not session.take_vessel(vessel):
		return false
	player.set_held(DishState.new(vessel))
	session.sound(&"grab", position)
	return true


func update_count(count: int) -> void:
	if _label == null:
		_label = WorldUI.make_label()
		_label.position.y = top_height() + 0.72  # clear of the far rim
		add_child(_label)
	_label.text = "x%d" % count
	_label.modulate = Color.WHITE if count > 0 else WorldUI.DANGER
