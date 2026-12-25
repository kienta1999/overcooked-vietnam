class_name UiDishGuide extends UiOverlay
## Every dish with a line saying what it is, for players who have never eaten them.

const ROWS := 7


func build_content() -> void:
	title_key = "MENU_DISHES"
	plate_rect = Rect2(120, 60, 1680, 960)
	stage.add_child(UiCanvas.new(_paint, Rect2(Vector2.ZERO, STAGE)))
	button("MENU_BACK", Rect2(760, 905, 400, 80), back)


## The fullest version of each dish, used as its picture.
static func dishes() -> Array:
	var ids: Array = []
	for id: String in UiData.recipes():
		if str(UiData.recipes()[id].vessel) != "roll":
			ids.append(id)
	return UiData.family_dishes(ids)


func _paint(c: UiCanvas) -> void:
	var list := dishes()
	for i in list.size():
		var family := UiData.family(list[i]).to_upper()
		var at := Vector2(165 + (i / ROWS) * 805, 170 + (i % ROWS) * 103)
		c.draw_style_box(UiStyle.box(UiStyle.PAPER, Color("cbb98f"), 2, 20), Rect2(at, Vector2(785, 95)))
		UiData.draw_dish(c, at + Vector2(56, 48), 88, list[i])
		UiStyle.text(c, at + Vector2(116, 28), tr("FAMILY_" + family), 32, UiStyle.CHILI_DARK, UiStyle.title_font(),
			HORIZONTAL_ALIGNMENT_LEFT, 0, UiStyle.INK, 650)
		UiStyle.text(c, at + Vector2(116, 68), tr("ABOUT_" + family), 26, UiStyle.INK, UiStyle.soft_font(),
			HORIZONTAL_ALIGNMENT_LEFT, 0, UiStyle.INK, 650)
