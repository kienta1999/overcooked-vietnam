class_name UiHowTo extends UiOverlay
## Controls for the three kinds of glyphs, and the rules in four steps.

const ACTIONS: Array = [["move", "CTRL_MOVE"], ["accept", "CTRL_GRAB"], ["interact", "CTRL_WORK"],
	["interact", "CTRL_THROW"], ["back", "CTRL_DASH"], ["switch", "CTRL_SWITCH"], ["pause", "CTRL_PAUSE"]]
## Seven rows of controls and four rules share the plate.
const ROW_TOP := 230.0
const ROW_STEP := 58.0
const RULES_HEAD := 648.0
const RULE_TOP := 704.0
const RULE_STEP := 46.0
const SETS: Array = [["ps", "PAD_PS", 1100.0], ["xbox", "PAD_XBOX", 1255.0], ["kb", "PAD_KB", 1410.0]]


func build_content() -> void:
	title_key = "MENU_HOWTO"
	plate_rect = Rect2(360, 60, 1200, 960)
	stage.add_child(UiCanvas.new(_paint, Rect2(Vector2.ZERO, STAGE)))
	button("MENU_BACK", Rect2(540, 905, 400, 80), back)
	button("MENU_DISHES", Rect2(980, 905, 400, 80), _open_dishes)


func _paint(c: UiCanvas) -> void:
	for set_info: Array in SETS:
		UiStyle.text(c, Vector2(set_info[2], 178), tr(set_info[1]), 28, UiStyle.JADE_DARK, UiStyle.heavy_font())
	var y := ROW_TOP
	for row: Array in ACTIONS:
		c.draw_style_box(UiStyle.box(UiStyle.PAPER, Color("cbb98f"), 2, 18), Rect2(430, y - 26, 1060, 52))
		UiStyle.text(c, Vector2(455, y), tr(row[1]), 30, UiStyle.INK, UiStyle.body_font(), HORIZONTAL_ALIGNMENT_LEFT, 0,
			UiStyle.INK, 610)
		for set_info: Array in SETS:
			UiGlyph.draw(c, Vector2(set_info[2], y), 21.0, set_info[0], row[0])
		y += ROW_STEP
	UiStyle.text(c, Vector2(960, RULES_HEAD), tr("HOWTO_HEAD"), 40, UiStyle.CHILI, UiStyle.title_font())
	for i in 4:
		var at := Vector2(470, RULE_TOP + i * RULE_STEP)
		c.draw_circle(at, 19, UiStyle.MUSTARD, true, -1.0, true)
		UiStyle.text(c, at, str(i + 1), 26, UiStyle.INK, UiStyle.title_font())
		UiStyle.text(c, at + Vector2(38, 0), tr("HOWTO_%d" % (i + 1)), 28, UiStyle.INK, UiStyle.soft_font(),
			HORIZONTAL_ALIGNMENT_LEFT, 0, UiStyle.INK, 1000)


func _open_dishes() -> void:
	var back_to := focused()
	var guide := UiDishGuide.new()
	guide.closed.connect(func() -> void: focus_item(back_to, true))
	add_child(guide)
