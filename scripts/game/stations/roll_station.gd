class_name RollStation extends Station
## R: collect the parts of a roll recipe, then hold interact. `held` is a DishState with
## vessel "roll" until it is rolled, then an ItemState named after the recipe. A mat that
## already matches a recipe can be rolled, or still take parts for a fuller one.

var _roll_time: float = GameData.num("roll_time")
var _rolled: float = 0.0


func is_ready_to_roll() -> bool:
	var mat: DishState = held as DishState
	return mat != null and session.book.match_recipe("roll", mat.parts) != ""


## A throw does not undo rolling that has begun.
func takes_throws() -> bool:
	return _rolled <= 0.0


func takes_item(item: ItemState) -> bool:
	if held is ItemState:
		return false
	var parts: Array[String] = []
	if held != null:
		parts = (held as DishState).parts
	return session.book.can_add("roll", parts, item.key())


func receive(item: ItemState) -> void:
	var mat: DishState = held as DishState
	if mat == null:
		mat = DishState.new("roll")
	mat.parts.append(item.key())
	set_held(mat)
	session.sound(&"place", position)


func on_grab(player: Player) -> bool:
	var mat: DishState = held as DishState
	if player.held is ItemState:
		var item: ItemState = player.held
		if not takes_item(item):
			return false
		player.set_held(null)
		receive(item)
		return true
	if player.held == null and mat != null:
		# Not rolled yet: give back the last part.
		var last: ItemState = ItemState.from_key(mat.parts.pop_back())
		player.set_held(last)
		set_held(null if mat.is_empty() else mat)
		session.sound(&"grab", position)
		return true
	if held is DishState:
		return false
	return super(player)


## Whatever lies on the mat burns with it.
func scorch() -> void:
	set_held(null)


func on_interact(_player: Player, delta: float) -> StringName:
	if not is_ready_to_roll():
		return &""
	_rolled = minf(_rolled + delta / _roll_time, 1.0)
	if _rolled >= 0.9999:
		var mat: DishState = held as DishState
		set_held(ItemState.new(StringName(session.book.match_recipe("roll", mat.parts))))
		session.sound(&"roll_done", position)
	_show()
	return &"roll"


func progress() -> float:
	return _rolled if _rolled > 0.0 and is_ready_to_roll() else -1.0


func _held_changed() -> void:
	# Any change to what is on the mat starts the rolling over.
	_rolled = 0.0
	_show()


func _show() -> void:
	_make_indicator().show_bar(progress(), WorldUI.WORK)
