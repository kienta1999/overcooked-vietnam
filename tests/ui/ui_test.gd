extends GutTest
## Shared setup: a throwaway save file, instant screen switches and the fake session.

const SAVE := "user://test_ui_save.json"
const FAKE := "res://tests/fakes/fake_session.gd"

var _old_path: String


func before_each() -> void:
	_old_path = SaveManager.path
	SaveManager.path = SAVE
	DirAccess.remove_absolute(SAVE)
	SaveManager.load_data()
	PlayerManager.clear()
	PlayerManager.name_override.clear()
	UiLanguage.system_language = "vi"
	TranslationServer.set_locale("vi")
	Game.transition_time = 0.0
	Game.session_factory = func(id: String, slots: Array[PlayerSlot]) -> Node:
		return (load(FAKE) as GDScript).call("create", id, slots) as Node


func after_each() -> void:
	Game._clear()
	Game.screen_name = &""
	Game.session_factory = Callable()
	UiLanguage.system_language = ""
	PlayerManager.clear()
	PlayerManager.name_override.clear()
	AudioManager.play_music(&"")
	DirAccess.remove_absolute(SAVE)
	DirAccess.remove_absolute(SAVE + ".bak")
	SaveManager.path = _old_path
	SaveManager.load_data()
	get_tree().paused = false
	TranslationServer.set_locale("vi")
	await frames()


func frames(count: int = 2) -> void:
	for i in count:
		await get_tree().process_frame


func send(event: InputEvent) -> void:
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	await frames()


func pad(button: JoyButton, device: int = 0) -> void:
	for down: bool in [true, false]:
		var e := InputEventJoypadButton.new()
		e.device = device
		e.button_index = button
		e.pressed = down
		await send(e)


func stick(axis: JoyAxis, value: float, device: int = 0) -> void:
	for v: float in [value, 0.0]:
		var e := InputEventJoypadMotion.new()
		e.device = device
		e.axis = axis
		e.axis_value = v
		await send(e)


func key(code: Key) -> void:
	for down: bool in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = down
		await send(e)


func wait_screen(screen_name: StringName, limit: int = 120) -> void:
	for i in limit:
		if Game.screen_name == screen_name and not Game.busy:
			break
		await get_tree().process_frame
	await frames()
	assert_eq(Game.screen_name, screen_name)


func focused_text() -> String:
	var c := (Game.screen as UiScreen).focused()
	return (c as Button).text if c is Button else ""
