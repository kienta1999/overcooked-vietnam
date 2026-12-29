extends Node
## Sound effects from a pool of players and crossfading music. Buses: Music, SFX.

const SFX_DIR := "res://assets/audio/sfx/"
const MUSIC_DIR := "res://assets/audio/music/"
const POOL_SIZE := 16
## The same sound asked for twice within this many milliseconds plays once.
const REPEAT_MS := 70
const STEADY: Array[StringName] = [&"countdown", &"go", &"time_low", &"finish", &"star", &"cook_done",
	&"order_new", &"order_expired", &"ui_ok", &"ui_back", &"train_horn", &"train_pass", &"boat_dock",
	&"combo_up", &"combo_lost", &"ogre_roar", &"ogre_full", &"ogre_sad"]
const URGENT_PITCH := 1.12
const MUSIC_DB := -6.0

var _streams: Dictionary = {}
var _pool: Array[AudioStreamPlayer] = []
var _next := 0
var _last_played: Dictionary = {}
var _music: Array[AudioStreamPlayer] = []
var _current := 0
## Running fade of each music player.
var _fades: Array[Tween] = [null, null]
var _track: StringName = &""
var _urgent := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for bus: String in ["Music", "SFX"]:
		if AudioServer.get_bus_index(bus) == -1:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
	for i in POOL_SIZE:
		var player := AudioStreamPlayer.new()
		player.bus = &"SFX"
		add_child(player)
		_pool.append(player)
	for i in 2:
		var player := AudioStreamPlayer.new()
		player.bus = &"Music"
		add_child(player)
		_music.append(player)


func variants(sfx_name: StringName) -> Array:
	if not _streams.has(sfx_name):
		var found: Array = []
		var i := 0
		while ResourceLoader.exists("%s%s_%d.wav" % [SFX_DIR, sfx_name, i]):
			found.append(load("%s%s_%d.wav" % [SFX_DIR, sfx_name, i]))
			i += 1
		_streams[sfx_name] = found
	return _streams[sfx_name]


func play(sfx_name: StringName, _at: Vector3 = Vector3.INF) -> void:
	var streams := variants(sfx_name)
	if streams.is_empty():
		return
	var now := Time.get_ticks_msec()
	if now - int(_last_played.get(sfx_name, -1000)) < REPEAT_MS:
		return
	_last_played[sfx_name] = now
	var player := _pool[_next]
	_next = (_next + 1) % POOL_SIZE
	player.stream = streams[randi() % streams.size()]
	player.pitch_scale = 1.0 if sfx_name in STEADY else randf_range(0.94, 1.06)
	player.play()


## &"menu", &"day", &"night", &"boss", or &"" to stop. Asking for the playing track does nothing.
func play_music(track: StringName) -> void:
	set_music_urgent(false)
	if track == _track:
		return
	_track = track
	var old := _music[_current]
	_current = 1 - _current
	var player := _music[_current]
	if old.playing:
		var fade_out := _new_fade(1 - _current)
		fade_out.tween_property(old, "volume_db", -50.0, 0.6)
		fade_out.tween_callback(old.stop)
	var file := "%s%s.ogg" % [MUSIC_DIR, track]
	if track == &"" or not ResourceLoader.exists(file):
		return
	var stream := load(file) as AudioStreamOggVorbis
	stream.loop = true
	player.stream = stream
	var fade_in := _new_fade(_current)
	player.volume_db = -30.0
	player.play()
	fade_in.tween_property(player, "volume_db", MUSIC_DB, 0.6)


## Ends the fade a player is in: a fade-out still running would stop the new track.
func _new_fade(index: int) -> Tween:
	if _fades[index] != null:
		_fades[index].kill()
	_fades[index] = create_tween()
	return _fades[index]


func current_track() -> StringName:
	return _track


func is_urgent() -> bool:
	return _urgent


func set_music_urgent(on: bool) -> void:
	_urgent = on
	for player: AudioStreamPlayer in _music:
		player.pitch_scale = URGENT_PITCH if on else 1.0


func set_bus_volume(bus: String, linear: float) -> void:
	var i := AudioServer.get_bus_index(bus)
	if i >= 0:
		AudioServer.set_bus_volume_db(i, linear_to_db(maxf(linear, 0.0001)))
		AudioServer.set_bus_mute(i, linear <= 0.001)
