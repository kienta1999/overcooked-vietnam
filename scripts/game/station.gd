class_name Station extends Node3D
## One 1 x 1 m tile that can hold at most one thing. Base class is also the grab table.

var code: String
var held: RefCounted = null
var tile: Vector2i
var session: GameSession
var model: Node3D
var top: Node3D

var _held_node: Node3D = null
var _held_key: String = ""
var _claimed_by: Player = null
var _claimed_tick: int = -1
var _indicator: WorldUI


func setup(p_session: GameSession, p_code: String, p_tile: Vector2i) -> void:
	session = p_session
	code = p_code
	tile = p_tile
	name = "Station_%d_%d" % [tile.x, tile.y]
	model = _make_model()
	add_child(model)
	top = model.find_child("Top", true, false) as Node3D
	if top == null:
		top = Marker3D.new()
		top.position.y = 0.9
		model.add_child(top)


func _make_model() -> Node3D:
	return Visuals.station(code)


static func visual_key(thing: RefCounted) -> String:
	if thing is ItemState:
		return (thing as ItemState).key()
	if thing is DishState:
		return (thing as DishState).key()
	return ""


static func make_visual(thing: RefCounted) -> Node3D:
	if thing is ItemState:
		return Visuals.item((thing as ItemState).key())
	var dish: DishState = thing as DishState
	return Visuals.dish(dish.vessel, dish.parts.duplicate(), dish.dirty)


## Height of the Top marker above the floor.
func top_height() -> float:
	var y: float = 0.0
	var n: Node3D = top
	while n != null and n != self:
		y += n.position.y
		n = n.get_parent() as Node3D
	return y


func set_held(value: RefCounted) -> void:
	held = value
	_held_changed()
	refresh()


func refresh() -> void:
	var key: String = visual_key(held)
	if key == _held_key:
		return
	_held_key = key
	if _held_node != null:
		_held_node.queue_free()
		_held_node = null
	if held != null:
		_held_node = make_visual(held)
		top.add_child(_held_node)
		_held_node.reset_physics_interpolation()


## Only one player may work a station in a given tick.
func claim(player: Player) -> bool:
	if _claimed_tick == session.tick_count and _claimed_by != player:
		return false
	_claimed_tick = session.tick_count
	_claimed_by = player
	return true


func can_accept(_thing: RefCounted) -> bool:
	return false


## Whether a thrown ingredient may land here.
func can_receive(item: ItemState) -> bool:
	return takes_throws() and takes_item(item) and not _is_ordered(held as DishState)


## A finished dish somebody is waiting for is not spoiled by a passing throw.
func _is_ordered(dish: DishState) -> bool:
	if dish == null:
		return false
	var recipe: String = session.book.match_recipe(dish.vessel, dish.parts)
	return recipe != "" and session.queue.orders.any(func(o: Order) -> bool: return o.recipe_id == recipe)


## False on stations that only ever take things from the hand.
func takes_throws() -> bool:
	return true


## Whether the ingredient fits, by hand or thrown: an empty station that accepts it,
## or a clean dish standing here that still has room for it.
func takes_item(item: ItemState) -> bool:
	if held == null:
		return can_accept(item)
	var dish: DishState = held as DishState
	return dish != null and not dish.dirty and session.book.can_add(dish.vessel, dish.parts, item.key())


## Takes an ingredient that takes_item() allows.
func receive(item: ItemState) -> void:
	if held == null:
		set_held(item)
	else:
		(held as DishState).parts.append(item.key())
		refresh()
	session.sound(&"place", position)


## Hold-to-work. Returns the animation to play, or &"" when there is nothing to do.
func on_interact(_player: Player, _delta: float) -> StringName:
	return &""


func tick(_delta: float) -> void:
	pass


func progress() -> float:
	return -1.0


func is_warning() -> bool:
	return false


## The grab button. Returns false when nothing could be done.
func on_grab(player: Player) -> bool:
	if player.held == null:
		return take(player)
	if player.held is ItemState:
		return _grab_with_item(player, player.held as ItemState)
	return _grab_with_dish(player, player.held as DishState)


func take(player: Player) -> bool:
	if held == null:
		return false
	var thing: RefCounted = held
	set_held(null)
	player.set_held(thing)
	session.sound(&"grab", position)
	return true


func place(player: Player) -> bool:
	var thing: RefCounted = player.held
	player.set_held(null)
	set_held(thing)
	session.sound(&"place", position)
	return true


func _grab_with_item(player: Player, item: ItemState) -> bool:
	if not takes_item(item):
		return false
	player.set_held(null)
	receive(item)
	return true


func _grab_with_dish(player: Player, dish: DishState) -> bool:
	if held == null:
		return place(player) if can_accept(dish) else false
	var item: ItemState = held as ItemState
	if item == null or dish.dirty or not session.book.can_add(dish.vessel, dish.parts, item.key()):
		return false
	dish.parts.append(item.key())
	set_held(null)
	player.refresh_held()
	session.sound(&"place", position)
	return true


func _held_changed() -> void:
	pass


func _make_indicator() -> WorldUI:
	if _indicator == null:
		_indicator = WorldUI.new()
		_indicator.position.y = top_height() + 0.75
		add_child(_indicator)
	return _indicator
