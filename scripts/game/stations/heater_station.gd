class_name HeaterStation extends Station
## P boil, G grill, S fry, E steam: cooks by itself, then burns. Stops during a blackout.

const WARN_SFX_EVERY: float = 0.8
const PUFF_EVERY: float = 0.6
const EPS: float = 0.0001

var kind: String = "boil"
var timer: CookTimer = null
## Seconds burnt food has been left here; at fire_after the heater catches fire.
var overheat: float = 0.0
## This food has burnt down and been put out: it does not light the heater a second time.
var _doused: bool = false
var _warn_in: float = 0.0
var _puff_in: float = 0.0
var _clock: float = 0.0
var _active: bool = false


func can_accept(thing: RefCounted) -> bool:
	var item: ItemState = thing as ItemState
	if item == null or item.heat != ItemState.Heat.RAW or GameData.heat_kind(item.id) != kind:
		return false
	return session.book.is_useful("%s:%s:cooked" % [item.id, "chopped" if item.chopped else "whole"])


func tick(delta: float) -> void:
	var powered: bool = not session.blackout
	_set_model_active(powered and timer != null and (held as ItemState).heat != ItemState.Heat.BURNT)
	if timer == null:
		return
	_clock += delta
	if powered:
		timer.tick(delta)
		var burnt: bool = (held as ItemState).heat == ItemState.Heat.BURNT
		# Only a level with an extinguisher has fire.
		var overheating: bool = burnt and not _doused and session.fires != null
		if overheating:
			overheat += delta
		_warn_in -= delta
		if (timer.is_warning() or overheating) and _warn_in <= 0.0:
			_warn_in = WARN_SFX_EVERY
			session.sound(&"burn_warning", position)
		_puff_in -= delta
		if _puff_in <= 0.0:
			_puff_in = PUFF_EVERY * (0.5 if overheating else 1.0)
			session.effect(&"smoke" if burnt else &"steam", position + Vector3(0, top_height() + 0.25, 0))
		if overheating and overheat >= GameData.num("fire_after") - EPS:
			# Refused while the station is still safe: tried again the next tick.
			session.fires.ignite(self)
	_show()


func set_burning(on: bool) -> void:
	super(on)
	overheat = 0.0
	_doused = not on
	if on:
		_set_model_active(false)


func progress() -> float:
	return -1.0 if timer == null else timer.progress()


func is_warning() -> bool:
	return timer != null and timer.is_warning()


func _held_changed() -> void:
	var item: ItemState = held as ItemState
	timer = null
	overheat = 0.0
	_doused = false
	_warn_in = 0.0
	_puff_in = 0.0
	if item != null:
		timer = CookTimer.for_kind(item, kind)
		timer.cooked.connect(_on_cooked)
		timer.burnt.connect(_on_burnt)
		session.sound(&"boil" if kind == "boil" or kind == "steam" else &"sizzle", position)
	_set_model_active(timer != null and not session.blackout)
	_show()


func _on_cooked() -> void:
	refresh()
	session.sound(&"cook_done", position)


func _on_burnt() -> void:
	refresh()
	session.sound(&"burnt", position)


func _set_model_active(on: bool) -> void:
	if on == _active:
		return
	_active = on
	if model.has_method(&"set_active"):
		model.call(&"set_active", on)


func _show() -> void:
	var ui: WorldUI = _make_indicator()
	if timer == null:
		ui.clear()
		return
	var item: ItemState = held as ItemState
	if item.heat == ItemState.Heat.BURNT:
		ui.show_icon(WorldUI.Icon.BURNT, _clock)
		if overheat > 0.0:
			ui.show_bar(minf(overheat / GameData.num("fire_after"), 1.0), WorldUI.DANGER, false)
	elif timer.is_warning():
		ui.show_icon(WorldUI.Icon.WARNING, _clock)
		ui.show_bar(timer.progress(), WorldUI.DANGER, false)
	elif item.heat == ItemState.Heat.COOKED:
		ui.show_icon(WorldUI.Icon.DONE, _clock)
		ui.show_bar(timer.progress(), WorldUI.HOT, false)
	else:
		ui.show_icon(WorldUI.Icon.NONE, _clock)
		ui.show_bar(timer.progress(), WorldUI.WORK)
