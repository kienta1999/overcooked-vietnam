class_name UiCanvas extends Control
## Control that draws through a callback: `painter.call(self)`.

var painter: Callable
var animated := false
var time := 0.0


func _init(p_painter: Callable = Callable(), p_rect: Rect2 = Rect2(), p_animated: bool = false) -> void:
	painter = p_painter
	position = p_rect.position
	size = p_rect.size
	animated = p_animated
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	time += delta
	if animated:
		queue_redraw()


func _draw() -> void:
	if painter.is_valid():
		painter.call(self)
