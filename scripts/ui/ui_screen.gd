class_name UiScreen extends Control
## Base of every menu. A 1920x1080 `stage` stays centred on wider or taller windows,
## and focus is moved with pads or keys through `items`.

const STAGE := Vector2(1920, 1080)

var stage: Control
var items: Array[Control] = []
var _focused: Control


func _ready() -> void:
	theme = UiStyle.theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stage = Control.new()
	stage.size = STAGE
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	build()
	add_child(stage)
	resized.connect(_center_stage)
	_center_stage()
	if not items.is_empty():
		focus_item.call_deferred(first_item(), true)


## Screens add their controls to `stage` (and backgrounds to self) here.
func build() -> void:
	pass


func first_item() -> Control:
	return items[0]


func _center_stage() -> void:
	stage.position = ((size - STAGE) / 2.0).floor()


func button(key: String, rect: Rect2, on_press: Callable, parent: Control = null) -> Button:
	var b := Button.new()
	b.text = key
	b.position = rect.position
	b.size = rect.size
	b.custom_minimum_size = rect.size
	b.pressed.connect(on_press)
	b.pressed.connect(AudioManager.play.bind(&"ui_ok"))
	add_item(b, parent)
	return b


func add_item(c: Control, parent: Control = null) -> void:
	c.focus_mode = Control.FOCUS_ALL
	c.mouse_entered.connect(func() -> void: focus_item(c, true))
	items.append(c)
	(parent if parent != null else stage).add_child(c)


func focus_item(c: Control, silent: bool = false) -> void:
	if not is_instance_valid(c) or not c.is_inside_tree():
		return
	if not silent and c != _focused:
		AudioManager.play(&"ui_move")
	_focused = c
	c.grab_focus()


func focused() -> Control:
	return _focused


func _usable(c: Control) -> bool:
	return c.is_visible_in_tree() and not (c is Button and (c as Button).disabled)


## Nearest item in a direction; wraps to the far end when there is none.
func _move(dir: Vector2) -> void:
	if _focused == null or not _usable(_focused):
		for c: Control in items:
			if _usable(c):
				focus_item(c)
				return
		return
	var from := _focused.get_global_rect().get_center()
	var best: Control = null
	var best_score := INF
	var wrap: Control = null
	var wrap_score := INF
	for c: Control in items:
		if c == _focused or not _usable(c):
			continue
		var d := c.get_global_rect().get_center() - from
		var along := d.dot(dir)
		var across := absf(d.dot(dir.orthogonal()))
		if along > 8.0:
			if along + across * 2.5 < best_score:
				best_score = along + across * 2.5
				best = c
		elif along + across * 2.5 < wrap_score:
			wrap_score = along + across * 2.5
			wrap = c
	if best != null or wrap != null:
		focus_item(best if best != null else wrap)


func _input(event: InputEvent) -> void:
	UiInput.track(event)
	if Game.busy or not is_visible_in_tree():
		return
	var device := UiInput.device_of(event)
	if UiInput.is_join_press(event) and PlayerManager.can_takeover(device):
		PlayerManager.takeover(device)
		get_viewport().set_input_as_handled()
		return
	var act := UiInput.action(event)
	if act != &"":
		get_viewport().set_input_as_handled()
		handle(act, device)


func handle(act: StringName, _device: int) -> void:
	match act:
		&"up": _move(Vector2.UP)
		&"down": _move(Vector2.DOWN)
		&"left", &"right":
			var dir := -1 if act == &"left" else 1
			if _focused != null and _focused.has_method("adjust"):
				_focused.call("adjust", dir)
			else:
				_move(Vector2(dir, 0))
		&"accept", &"start": activate()
		&"back": back()


func activate() -> void:
	if _focused == null or not _usable(_focused):
		return
	if _focused is Button:
		(_focused as Button).pressed.emit()
	elif _focused.has_method("adjust"):
		_focused.call("adjust", 1)


func back() -> void:
	pass


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and stage != null:
		_redraw_all(self)


func _redraw_all(node: Node) -> void:
	if node is CanvasItem:
		(node as CanvasItem).queue_redraw()
	for child: Node in node.get_children():
		_redraw_all(child)
