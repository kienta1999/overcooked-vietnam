class_name UiTitle extends UiScreen
## Title screen.


func build() -> void:
	add_child(UiBackdrop.new())
	stage.add_child(UiCanvas.new(_paint_sign, Rect2(0, 0, 1920, 520), true))
	button("MENU_PLAY", Rect2(730, 515, 460, 96), Game.goto_lobby)
	button("MENU_HOWTO", Rect2(730, 635, 460, 84), _open_howto)
	button("MENU_SETTINGS", Rect2(730, 743, 460, 84), _open_settings)
	button("MENU_QUIT", Rect2(730, 851, 460, 84), func() -> void: get_tree().quit())
	stage.add_child(_bar())


func _bar() -> UiHintBar:
	var bar := UiHintBar.new([["move", "HINT_MOVE"], ["accept", "HINT_SELECT"]])
	bar.position = Vector2(0, 990)
	return bar


func _paint_sign(c: UiCanvas) -> void:
	var bob := sin(c.time * 1.6) * 4.0
	var rect := Rect2(520, 140 + bob, 880, 320)
	for hx: float in [640.0, 1280.0]:
		c.draw_line(Vector2(hx, -200), Vector2(hx, rect.position.y + 10), UiStyle.INK, 6, true)
	UiStyle.plate(c, rect, UiStyle.CHILI, UiStyle.CREAM, 70)
	UiStyle.text(c, Vector2(960, rect.position.y + 142), tr("GAME_TITLE"), 150, UiStyle.CREAM, UiStyle.title_font(),
		HORIZONTAL_ALIGNMENT_CENTER, 22, UiStyle.CHILI_DARK, 790)
	var ribbon := Rect2(650, rect.position.y + 232, 620, 62)
	c.draw_style_box(UiStyle.box(UiStyle.MUSTARD, UiStyle.INK, 4, 31), ribbon)
	UiStyle.text(c, ribbon.get_center(), tr("GAME_TAGLINE"), 32, UiStyle.INK, UiStyle.heavy_font(),
		HORIZONTAL_ALIGNMENT_CENTER, 0, UiStyle.INK, 580)


func _open_settings() -> void:
	_open(UiSettingsScreen.new())


func _open_howto() -> void:
	_open(UiHowTo.new())


func _open(overlay: UiOverlay) -> void:
	var back_to := focused()
	overlay.closed.connect(func() -> void: focus_item(back_to, true))
	add_child(overlay)


func back() -> void:
	focus_item(items[0])
