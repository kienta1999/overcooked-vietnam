class_name UiSettings extends RefCounted
## Applies the saved settings to audio, window and 3D rendering.

const LOW := 0
const MEDIUM := 1
const HIGH := 2


static func apply_all(tree: SceneTree) -> void:
	AudioManager.set_bus_volume("Music", int(SaveManager.setting("music", 7)) / 10.0)
	AudioManager.set_bus_volume("SFX", int(SaveManager.setting("sfx", 9)) / 10.0)
	TranslationServer.set_locale(UiLanguage.current())
	UiStyle.use_language(UiLanguage.current())
	apply_window()
	apply_quality(tree, int(SaveManager.setting("quality", HIGH)))


static func apply_window() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var full := bool(SaveManager.setting("fullscreen", true))
	var mode := DisplayServer.window_get_mode()
	var is_full := mode == DisplayServer.WINDOW_MODE_FULLSCREEN or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
	if full != is_full:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if full else DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if bool(SaveManager.setting("vsync", true))
		else DisplayServer.VSYNC_DISABLED)


## Low: no AA, no SSAO or glow, 70 % scale. Medium: 2x AA, glow only. High: 4x AA and everything the level set.
static func apply_quality(tree: SceneTree, quality: int) -> void:
	var view := tree.root
	view.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][clampi(quality, 0, 2)]
	view.scaling_3d_scale = [0.7, 0.85, 1.0][clampi(quality, 0, 2)]
	for node: Node in view.find_children("*", "WorldEnvironment", true, false):
		var env := (node as WorldEnvironment).environment
		if env == null:
			continue
		if not env.has_meta("base_ssao"):
			env.set_meta("base_ssao", env.ssao_enabled)
			env.set_meta("base_glow", env.glow_enabled)
		env.ssao_enabled = bool(env.get_meta("base_ssao")) and quality == HIGH
		env.glow_enabled = bool(env.get_meta("base_glow")) and quality != LOW
