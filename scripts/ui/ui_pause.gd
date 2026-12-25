class_name UiPause extends UiScreen
## Pause menu shown over the frozen kitchen.


func build() -> void:
	var shade := ColorRect.new()
	shade.color = Color(0.18, 0.08, 0.06, 0.62)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	stage.add_child(UiCanvas.new(_paint, Rect2(Vector2.ZERO, STAGE)))
	button("PAUSE_RESUME", Rect2(730, 360, 460, 90), Game.close_pause)
	button("PAUSE_RESTART", Rect2(730, 478, 460, 90), Game.restart_level)
	button("MENU_SETTINGS", Rect2(730, 596, 460, 90), _open_settings)
	button("PAUSE_QUIT", Rect2(730, 714, 460, 90), Game.goto_level_select)


func _paint(c: UiCanvas) -> void:
	UiStyle.plate(c, Rect2(650, 190, 620, 690), UiStyle.CREAM, UiStyle.CHILI, 48)
	UiStyle.plate(c, Rect2(710, 150, 500, 130), UiStyle.CHILI, UiStyle.CREAM, 60, false)
	UiStyle.text(c, Vector2(960, 215), tr("PAUSE_TITLE"), 68, UiStyle.CREAM, UiStyle.title_font())


func _open_settings() -> void:
	var back_to := focused()
	var overlay := UiSettingsScreen.new()
	overlay.closed.connect(func() -> void: focus_item(back_to, true))
	add_child(overlay)


func back() -> void:
	AudioManager.play(&"ui_back")
	Game.close_pause()


func handle(act: StringName, device: int) -> void:
	# Options / Enter closes the menu; Esc is "back"
	if act == &"start":
		back()
	else:
		super.handle(act, device)
