extends Node
## Prints what bots earn against the star thresholds, for tuning `star_ratio` and `star_players`.
## godot --headless res://tools/money.tscn -- <level_id,...> <players,...> [seed,...] [nothrow]

const SPEEDUP: int = 20


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	Engine.physics_ticks_per_second = 60 * SPEEDUP
	Engine.time_scale = SPEEDUP
	Engine.max_physics_steps_per_frame = SPEEDUP * 3
	var seeds: PackedStringArray = args[2].split(",") if args.size() > 2 else PackedStringArray(["11"])
	for level_id: String in args[0].split(","):
		for count: String in args[1].split(","):
			for game_seed: String in seeds:
				await _play(level_id, count.to_int(), game_seed.to_int())
	get_tree().quit()


func _play(level_id: String, count: int, game_seed: int) -> void:
	var slots: Array[PlayerSlot] = []
	for i: int in count:
		slots.append(PlayerSlot.new(i, -2))
	var s: GameSession = GameSession.create(level_id, slots, game_seed)
	add_child(s)
	var director: BotDirector = BotDirector.attach(s)
	director.throws = not OS.get_cmdline_user_args().has("nothrow")
	while s.phase != GameSession.Phase.DONE:
		await get_tree().physics_frame
	print("money %s players=%d seed=%d money=%d thresholds=%s throws=%d catches=%d stall=%.1f in_order=%d/%d" % [level_id, count, game_seed, s.score.money,
			s.score.thresholds, s.throws, s.catches, director.longest_stall, s.queue.in_order, s.score.served_count])
	director.detach()
	s.queue_free()
	await get_tree().process_frame
