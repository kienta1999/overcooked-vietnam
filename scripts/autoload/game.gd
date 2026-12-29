extends Node
## Switches between screens and owns the running level.

signal screen_changed(screen_name: StringName)

const SESSION_PATH := "res://scripts/game/game_session.gd"
const FAKE_SESSION_PATH := "res://tests/fakes/fake_session.gd"
const HUD_PATH := "res://scenes/ui/hud.tscn"
const FX_NAMES: Array[StringName] = [&"chop", &"steam", &"smoke", &"splash", &"dash", &"coins", &"poof", &"slam"]
const DAY_LEVELS: Array[String] = ["pho_sang", "xe_banh_mi", "ha_noi", "hue", "da_nang"]

## Seconds for each half of the screen wipe; tests set 0 for instant switches.
var transition_time := 0.2
## (level_id, slots) -> session node. Tests override it; empty means the real GameSession.
var session_factory: Callable

var screen_name: StringName = &""
var screen: Node
var session: Node
var hud: Node
var pause_menu: Node
var level_id := ""
var busy := false

var _pending: Callable
var _wipe: UiTransition
var _fps: Label
var _ui: CanvasLayer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ui = CanvasLayer.new()
	_ui.layer = 20  # menus sit above the HUD (layer 10)
	add_child(_ui)
	_wipe = UiTransition.new()
	add_child(_wipe)
	var layer := CanvasLayer.new()
	layer.layer = 110
	add_child(layer)
	_fps = Label.new()
	_fps.position = Vector2(8, 4)
	_fps.add_theme_font_override("font", UiStyle.body_font())
	_fps.add_theme_font_size_override("font_size", 22)
	_fps.add_theme_color_override("font_color", Color.WHITE)
	_fps.add_theme_color_override("font_outline_color", UiStyle.INK)
	_fps.add_theme_constant_override("outline_size", 6)
	layer.add_child(_fps)
	SaveManager.setting_changed.connect(_on_setting_changed)
	UiSettings.apply_all.call_deferred(get_tree())


func _process(_delta: float) -> void:
	_fps.visible = bool(SaveManager.setting("show_fps", false))
	if _fps.visible:
		_fps.text = "%d FPS" % Engine.get_frames_per_second()


func _on_setting_changed(_key: String, _value: Variant) -> void:
	UiSettings.apply_all(get_tree())


func goto_menu() -> void:
	_switch(&"menu", func() -> Node: return UiTitle.new())


func goto_lobby() -> void:
	_switch(&"lobby", func() -> Node: return UiLobby.new())


func goto_level_select() -> void:
	_switch(&"level_select", func() -> Node: return UiLevelSelect.new())


func _switch(next_name: StringName, factory: Callable) -> void:
	if busy:
		_pending = _switch.bind(next_name, factory)
		return
	busy = true
	if transition_time > 0.0:
		await _wipe.cover(transition_time)
	_clear()
	screen_name = next_name
	screen = factory.call()
	_ui.add_child(screen)
	AudioManager.play_music(&"menu")
	_finish_switch()


func _finish_switch() -> void:
	busy = false
	screen_changed.emit(screen_name)
	if transition_time > 0.0:
		_wipe.reveal(transition_time)
	_run_pending()


func _run_pending() -> void:
	if _pending.is_valid():
		var next := _pending
		_pending = Callable()
		next.call()


func _clear() -> void:
	get_tree().paused = false
	for node: Variant in [pause_menu, hud, screen, session]:
		_drop(node)
	pause_menu = null
	hud = null
	screen = null
	session = null


func _drop(node: Variant) -> void:
	if is_instance_valid(node):
		var n := node as Node
		n.get_parent().remove_child(n)
		n.queue_free()


func music_for(id: String) -> StringName:
	if id == "chan_tinh":
		return &"boss"
	return &"day" if id in DAY_LEVELS else &"night"


func _create_session(id: String) -> Node:
	var slots: Array[PlayerSlot] = PlayerManager.slots.duplicate()
	if session_factory.is_valid():
		return session_factory.call(id, slots)
	for path: String in [SESSION_PATH, FAKE_SESSION_PATH]:
		if ResourceLoader.exists(path):
			var script := load(path) as GDScript
			return script.call("create", id, slots, randi()) as Node
	push_error("No game session script found")
	return null


## Loading screen, shader warm-up, then the level with its HUD.
func start_level(id: String) -> void:
	if busy:
		_pending = start_level.bind(id)
		return
	busy = true
	if PlayerManager.slots.is_empty():
		PlayerManager.join(PlayerManager.KEYBOARD)
	if transition_time > 0.0:
		await _wipe.cover(transition_time)
	_clear()
	level_id = id
	screen_name = &"loading"
	var loading := UiLoading.new()
	loading.level_id = id
	screen = loading
	_ui.add_child(loading)
	AudioManager.play_music(&"")
	# paused until the loading screen goes, so the countdown has not started
	get_tree().paused = true
	screen_changed.emit(screen_name)
	if transition_time > 0.0:
		await _wipe.reveal(transition_time)
		await _frames(2)
	session = _create_session(id)
	if session == null:
		busy = false
		goto_level_select()
		return
	session.process_mode = Node.PROCESS_MODE_PAUSABLE
	hud = (load(HUD_PATH) as PackedScene).instantiate()
	hud.process_mode = Node.PROCESS_MODE_PAUSABLE
	hud.call("setup", session)
	add_child(session)
	add_child(hud)
	UiSettings.apply_quality(get_tree(), int(SaveManager.setting("quality", UiSettings.HIGH)))
	if session.has_signal(&"sfx"):
		session.connect(&"sfx", AudioManager.play)
	if session.has_signal(&"finished"):
		session.connect(&"finished", show_results)
	await _warm_up()
	if transition_time > 0.0:
		await _wipe.cover(transition_time)
	_drop(loading)
	screen = null
	screen_name = &"level"
	# A pad may have gone missing before or during loading: its owner is waited for.
	get_tree().paused = not PlayerManager.disconnected_slots().is_empty()
	AudioManager.play_music(music_for(id))
	_finish_switch()


## Draws every effect once behind the loading screen so its shader compiles now.
func _warm_up() -> void:
	var holder := Node3D.new()
	holder.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(holder)
	for i in FX_NAMES.size():
		Visuals.fx(FX_NAMES[i], holder, Vector3(i - 3.0, 1.0, 0.0))
	await _frames(12 if transition_time > 0.0 else 1)
	holder.queue_free()


func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame


## Called when the session finishes; the frozen kitchen stays visible behind the results.
func show_results(result: Dictionary) -> void:
	if screen_name == &"results":
		return
	if busy:
		_pending = show_results.bind(result)
		return
	SaveManager.record(result)
	get_tree().paused = false
	for node: Variant in [pause_menu, hud, screen]:
		_drop(node)
	pause_menu = null
	hud = null
	if is_instance_valid(session):
		# deferred: the signal is usually emitted from the session's own physics step
		session.set_deferred("process_mode", Node.PROCESS_MODE_DISABLED)
	screen_name = &"results"
	var results := UiResults.new()
	results.result = result
	screen = results
	_ui.add_child(results)
	AudioManager.play_music(&"menu")
	screen_changed.emit(screen_name)


func restart_level() -> void:
	start_level(level_id)


func open_pause() -> void:
	if screen_name != &"level" or is_instance_valid(pause_menu) or busy:
		return
	get_tree().paused = true
	pause_menu = UiPause.new()
	_ui.add_child(pause_menu)
	AudioManager.play(&"ui_ok")


func close_pause() -> void:
	if not is_instance_valid(pause_menu):
		return
	_drop(pause_menu)
	pause_menu = null
	get_tree().paused = not PlayerManager.disconnected_slots().is_empty()


func _input(event: InputEvent) -> void:
	UiInput.track(event)
	if screen_name != &"level" or is_instance_valid(pause_menu) or busy:
		if busy:
			UiInput.action(event)
		return
	# No menu is listening: follow the sticks, so one held down is not a new push later.
	UiInput.action(event)
	var key := event as InputEventKey
	var button := event as InputEventJoypadButton
	if (key != null and key.pressed and not key.echo and key.keycode == KEY_ESCAPE) \
			or (button != null and button.pressed and button.button_index == JOY_BUTTON_START):
		open_pause()
		get_viewport().set_input_as_handled()
