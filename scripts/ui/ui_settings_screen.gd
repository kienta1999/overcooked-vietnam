class_name UiSettingsScreen extends UiOverlay
## Audio, video, language and accessibility settings, saved as they change.

var _y := 165.0


func build_content() -> void:
	title_key = "MENU_SETTINGS"
	var levels: Array = range(11)
	var toggle: Array = [false, true]
	var off_on: Array = ["OPT_OFF", "OPT_ON"]
	_row("SET_MUSIC", "music", levels, [], 7)
	_row("SET_SFX", "sfx", levels, [], 9)
	_row("SET_VIBRATION", "vibration", toggle, off_on, true)
	_row("SET_FULLSCREEN", "fullscreen", toggle, off_on, true)
	_row("SET_VSYNC", "vsync", toggle, off_on, true)
	_row("SET_QUALITY", "quality", [0, 1, 2], ["OPT_LOW", "OPT_MEDIUM", "OPT_HIGH"], 2)
	_row("SET_LANGUAGE", "language", UiLanguage.CODES, UiLanguage.name_keys(), UiLanguage.current())
	_row("SET_FPS", "show_fps", toggle, off_on, false)
	_row("SET_UNLOCK", "unlock_all", toggle, off_on, false)
	button("MENU_BACK", Rect2(760, 905, 400, 80), back)


func _row(label: String, key: String, values: Array, names: Array, fallback: Variant) -> void:
	var row := UiOptionRow.new(label, values, names, SaveManager.setting(key, fallback))
	row.position = Vector2(540, _y)
	row.size = Vector2(840, 68)
	_y += 80.0
	row.changed.connect(func(v: Variant) -> void:
		SaveManager.set_setting(key, v)
		if key == "sfx":
			AudioManager.play(&"serve")
		elif key == "vibration" and v:
			PlayerManager.rumble(UiInput.last_device, 0.5, 0.5, 0.25))
	add_item(row)
