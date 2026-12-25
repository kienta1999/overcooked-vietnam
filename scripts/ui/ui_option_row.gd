class_name UiOptionRow extends Control
## One setting: name on the left, value on the right, changed with left and right.

signal changed(value: Variant)

var label_key: String
var values: Array
var names: Array  # translation keys or plain text, one per value; empty = bar meter
var index := 0


func _init(p_label: String, p_values: Array, p_names: Array, current: Variant) -> void:
	label_key = p_label
	values = p_values
	names = p_names
	index = maxi(values.find(current), 0)
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)


func value() -> Variant:
	return values[index]


func adjust(dir: int) -> void:
	var next := index + dir
	if names.size() == 2:
		next = posmod(next, 2)
	next = clampi(next, 0, values.size() - 1)
	if next == index:
		return
	index = next
	AudioManager.play(&"ui_move")
	queue_redraw()
	changed.emit(values[index])


func _gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click == null or not click.pressed or click.button_index != MOUSE_BUTTON_LEFT:
		return
	grab_focus()
	var dir := -1 if click.position.x < size.x * 0.74 else 1
	# clicking the last value wraps to the first
	if dir == 1 and index == values.size() - 1:
		dir = -index
	adjust(dir)


func _draw() -> void:
	var on := has_focus()
	draw_style_box(UiStyle.box(UiStyle.MUSTARD if on else UiStyle.PAPER, UiStyle.CHILI if on else Color("cbb98f"),
		6 if on else 3, 20), Rect2(Vector2.ZERO, size))
	var mid := size.y / 2.0
	UiStyle.text(self, Vector2(28, mid), tr(label_key), 30, UiStyle.INK, UiStyle.body_font(),
		HORIZONTAL_ALIGNMENT_LEFT, 0, UiStyle.INK, size.x * 0.5)
	var center := Vector2(size.x * 0.74, mid)
	if names.is_empty():
		var step := 24.0
		var x := center.x - step * (values.size() - 1) / 2.0
		for i in range(1, values.size()):
			var h := 12.0 + i * 2.2
			draw_rect(Rect2(x + (i - 1) * step, mid + 17 - h, 17, h), UiStyle.JADE if i <= index else Color("d8c8a6"))
	else:
		UiStyle.text(self, center, tr(names[index]), 30, UiStyle.INK, UiStyle.heavy_font())
	for side: float in [-1.0, 1.0]:
		var tip := center + Vector2(side * 165, 0)
		var live := names.size() == 2 or (index > 0 if side < 0 else index < values.size() - 1)
		draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(-side * 18, -14), tip + Vector2(-side * 18, 14)]),
			UiStyle.CHILI if live else Color("cbb98f"))
