extends Node
## Plays a level with bots for Godot's movie writer, which records picture and sound.
## User args: <level_id> <from second> <length in seconds> [players] [rng seed, default 5]
## The run up to <from second> is recorded too, sped up and without 3D: tools/movie.sh cuts it off.

const SPEEDUP: int = 16
const HUD_PATH: String = "res://scenes/ui/hud.tscn"
const SETTLE_FRAMES: int = 10


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var level_id: String = args[0]
	var from: float = args[1].to_float()
	var length: float = args[2].to_float()
	var count: int = clampi(args[3].to_int() if args.size() > 3 else 4, 1, 4)

	var game_seed: int = args[4].to_int() if args.size() > 4 else 5

	var slots: Array[PlayerSlot] = []
	for i: int in count:
		slots.append(PlayerSlot.new(i, -2))
	var session: GameSession = GameSession.create(level_id, slots, game_seed)
	add_child(session)
	BotDirector.attach(session)
	var hud: Node = (load(HUD_PATH) as PackedScene).instantiate()
	add_child(hud)
	hud.call(&"setup", session)

	if from > 0.0:
		get_viewport().disable_3d = true
		Engine.physics_ticks_per_second = 60 * SPEEDUP
		Engine.time_scale = SPEEDUP
		Engine.max_physics_steps_per_frame = SPEEDUP * 4
		var target: int = int((GameSession.COUNTDOWN_TIME + from) * 60.0)
		while session.tick_count < target:
			await get_tree().physics_frame
		Engine.physics_ticks_per_second = 60
		Engine.time_scale = 1.0
		get_viewport().disable_3d = false
	AudioManager.play_music(Game.music_for(level_id))
	for i: int in SETTLE_FRAMES:
		await get_tree().process_frame
	var first: int = Engine.get_process_frames()
	var start: int = session.tick_count
	print("MOVIE first_frame=%d" % first)
	while session.tick_count < start + int(length * 60.0) and session.phase != GameSession.Phase.DONE:
		await get_tree().process_frame
	print("MOVIE money=%d frames=%d" % [session.score.money, Engine.get_process_frames() - first])
	print("MOVIE throws=%d catches=%d" % [session.throws, session.catches])
	get_tree().quit()
