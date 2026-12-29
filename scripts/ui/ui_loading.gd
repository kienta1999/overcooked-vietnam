class_name UiLoading extends UiScreen
## Covers the kitchen while shaders warm up.

const TIPS := 6

var level_id := ""


func build() -> void:
	var bg := UiCanvas.new(_paint_bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(bg)
	stage.add_child(UiCanvas.new(_paint, Rect2(Vector2.ZERO, STAGE), true))


func _paint_bg(c: UiCanvas) -> void:
	c.draw_rect(Rect2(Vector2.ZERO, c.size), UiStyle.JADE_DARK)
	var y := 0.0
	var row := 0
	while y < c.size.y + 80:
		var x := 40.0 * (row % 2)
		while x < c.size.x + 80:
			c.draw_circle(Vector2(x, y), 9, UiStyle.JADE, true, -1.0, true)
			x += 80.0
		y += 70.0
		row += 1


func _paint(c: UiCanvas) -> void:
	UiStyle.plate(c, Rect2(560, 150, 800, 120), UiStyle.CHILI, UiStyle.CREAM, 60)
	UiStyle.text(c, Vector2(960, 210), tr(UiData.level_key(level_id)), 64, UiStyle.CREAM, UiStyle.title_font(),
		HORIZONTAL_ALIGNMENT_CENTER, 0, UiStyle.INK, 700)
	var bowl := Vector2(960, 540)
	for k in 3:
		var pts := PackedVector2Array()
		for j in 22:
			pts.append(bowl + Vector2((k - 1) * 70 + sin(j * 0.42 - c.time * 3.0 + k * 2) * 18, -40 - j * 8))
		c.draw_polyline(pts, Color(1, 0.97, 0.9, 0.7), 14, true)
	var half := PackedVector2Array()
	for k in 33:
		var a := PI * k / 32.0
		half.append(bowl + Vector2(cos(a) * 180, sin(a) * 140))
	c.draw_colored_polygon(half, UiStyle.CREAM)
	half.append(half[0])
	c.draw_polyline(half, UiStyle.INK, 8, true)
	c.draw_line(bowl + Vector2(-158, 58), bowl + Vector2(158, 58), UiStyle.CHILI, 18, true)
	c.draw_style_box(UiStyle.box(UiStyle.CREAM, UiStyle.INK, 6, 14), Rect2(bowl + Vector2(-70, 130), Vector2(140, 34)))
	UiStyle.text(c, Vector2(960, 800), tr("LOADING"), 46, UiStyle.CREAM, UiStyle.title_font())
	var tip := tip_key(level_id)
	UiStyle.text(c, Vector2(960, 880), tr(tip), 32, UiStyle.MUSTARD, UiStyle.soft_font(),
		HORIZONTAL_ALIGNMENT_CENTER, 0, UiStyle.INK, 1500)


## The tip a level's loading screen shows, the same every time.
static func tip_key(id: String) -> String:
	if UiData.is_boss(id):
		return "TIP_BOSS"
	return "TIP_%d" % (1 + absi(id.hash()) % TIPS)


func handle(_act: StringName, _device: int) -> void:
	pass
