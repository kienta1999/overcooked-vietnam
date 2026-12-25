class_name UiTransition extends CanvasLayer
## A shop-awning shutter that drops over the screen and lifts again.

var _shutter: UiCanvas
var _tween: Tween


func _init() -> void:
	layer = 100


func _ready() -> void:
	_shutter = UiCanvas.new(_paint)
	_shutter.visible = false
	add_child(_shutter)


func _paint(c: CanvasItem) -> void:
	var s: Vector2 = (c as Control).size
	var stripe := s.x / 16.0
	for i in 16:
		var color := UiStyle.CHILI if i % 2 == 0 else UiStyle.CREAM
		c.draw_rect(Rect2(i * stripe, 0, stripe + 1, s.y - stripe), color)
		c.draw_circle(Vector2((i + 0.5) * stripe, s.y - stripe), stripe / 2.0, color, true, -1.0, true)


func cover(seconds: float) -> void:
	var view := _shutter.get_viewport_rect().size
	_shutter.size = view + Vector2(0, view.x / 8.0)
	_shutter.position = Vector2(0, -_shutter.size.y)
	_shutter.visible = true
	_shutter.mouse_filter = Control.MOUSE_FILTER_STOP
	await _slide(0.0, seconds)


func reveal(seconds: float) -> void:
	await _slide(-_shutter.size.y, seconds)
	_shutter.visible = false


func _slide(to: float, seconds: float) -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_tween.tween_property(_shutter, "position:y", to, seconds).set_trans(Tween.TRANS_CUBIC)
	await _tween.finished
