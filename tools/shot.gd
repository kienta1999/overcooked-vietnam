extends Node
## Renders a level played by bots and saves one screenshot.
## User args: <out.png> [level_id] [seconds] [players]

const SPEEDUP: int = 16
const SETTLE_FRAMES: int = 16
const HUD_PATH: String = "res://scenes/ui/hud.tscn"


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.is_empty():
		printerr("usage: shot.sh <out.png> [level_id] [seconds] [players]")
		get_tree().quit(1)
		return
	var out: String = args[0]
	var level_id: String = args[1] if args.size() > 1 else "pho_sang"
	var seconds: float = args[2].to_float() if args.size() > 2 else 30.0
	var count: int = clampi(args[3].to_int() if args.size() > 3 else 4, 1, 4)

	var slots: Array[PlayerSlot] = []
	for i: int in count:
		slots.append(PlayerSlot.new(i, -2))
	var session: GameSession = GameSession.create(level_id, slots, 5)
	add_child(session)
	var director: BotDirector = BotDirector.attach(session)
	if ResourceLoader.exists(HUD_PATH):
		var hud: Node = (load(HUD_PATH) as PackedScene).instantiate()
		add_child(hud)
		if hud.has_method(&"setup"):
			hud.call(&"setup", session)

	# Play up to the wanted moment without drawing anything.
	var target: int = int((GameSession.COUNTDOWN_TIME + seconds) * 60.0) - SETTLE_FRAMES
	# Skipping the 3D pass matters: software rendering takes seconds per frame.
	RenderingServer.render_loop_enabled = false
	get_viewport().disable_3d = true
	Engine.physics_ticks_per_second = 60 * SPEEDUP
	Engine.time_scale = SPEEDUP
	Engine.max_physics_steps_per_frame = SPEEDUP * 2
	while session.tick_count < target and session.phase != GameSession.Phase.DONE:
		await get_tree().physics_frame
	Engine.physics_ticks_per_second = 60
	Engine.time_scale = 1.0
	RenderingServer.render_loop_enabled = true
	get_viewport().disable_3d = false
	for i: int in SETTLE_FRAMES:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var error: Error = get_viewport().get_texture().get_image().save_png(out)
	print("shot %s: level %s, %.0f s left, money %d (%s)" % [out, level_id, session.time_left, session.score.money, error_string(error)])
	director.detach()
	get_tree().quit(0 if error == OK else 1)
