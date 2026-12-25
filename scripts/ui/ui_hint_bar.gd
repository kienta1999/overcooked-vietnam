class_name UiHintBar extends Control
## Row of "glyph + label" prompts that follows the last used device.

const R := 22.0
const SIZE := 28

var items: Array = []  # [button, translation key]
var _shown := ""


func _init(p_items: Array = []) -> void:
	items = p_items
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(1920, 64)


func _process(_delta: float) -> void:
	var now := PlayerManager.glyph_set(UiInput.last_device) + TranslationServer.get_locale()
	if now != _shown:
		_shown = now
		queue_redraw()


func _draw() -> void:
	var set_name := PlayerManager.glyph_set(UiInput.last_device)
	var font := UiStyle.body_font()
	var total := -36.0
	for item: Array in items:
		total += UiGlyph.width(set_name, item[0], R) + 12.0 \
			+ font.get_string_size(tr(item[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE).x + 36.0
	var x := (size.x - total) / 2.0
	draw_style_box(UiStyle.box(Color(0.23, 0.12, 0.1, 0.86), Color.TRANSPARENT, 0, 32),
		Rect2(x - 26, 0, total + 52, size.y))
	for item: Array in items:
		var w := UiGlyph.width(set_name, item[0], R)
		UiGlyph.draw(self, Vector2(x + w / 2.0, size.y / 2.0), R, set_name, item[0])
		x += w + 12.0
		x += UiStyle.text(self, Vector2(x, size.y / 2.0), tr(item[1]), SIZE, UiStyle.CREAM, font,
			HORIZONTAL_ALIGNMENT_LEFT) + 36.0
