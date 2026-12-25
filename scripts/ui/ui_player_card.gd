class_name UiPlayerCard extends Control
## One lobby seat: colour, symbol, the character on a little stage, and how to join.

const W := 400.0
const H := 660.0

var index: int
var slot: PlayerSlot
var _character: CharacterVisual
var _view: SubViewportContainer
var _pop := 0.0
var _time := 0.0


func _init(p_index: int) -> void:
	index = p_index
	size = Vector2(W, H)
	pivot_offset = size / 2.0


func _ready() -> void:
	_view = SubViewportContainer.new()
	_view.position = Vector2(22, 112)
	_view.size = Vector2(W - 44, 420)
	_view.stretch = true
	_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view.visible = false
	add_child(_view)
	var port := SubViewport.new()
	port.own_world_3d = true
	port.transparent_bg = true
	port.msaa_3d = Viewport.MSAA_4X
	_view.add_child(port)
	_build_stage(port)


func _build_stage(port: SubViewport) -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("ffe7c4")
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var world := WorldEnvironment.new()
	world.environment = env
	port.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 35, 0)
	sun.light_color = Color("fff0d8")
	sun.shadow_enabled = true
	port.add_child(sun)
	var camera := Camera3D.new()
	camera.fov = 30.0
	camera.position = Vector3(0, 1.55, 4.8)
	camera.rotation_degrees = Vector3(-10, 0, 0)
	port.add_child(camera)
	var disc := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.72
	mesh.bottom_radius = 0.82
	mesh.height = 0.18
	mesh.radial_segments = 48
	var material := StandardMaterial3D.new()
	material.albedo_color = UiStyle.PLAYER_COLORS[index].lerp(UiStyle.CREAM, 0.25)
	mesh.material = material
	disc.mesh = mesh
	disc.position.y = -0.09
	port.add_child(disc)
	_character = Visuals.character(index)
	port.add_child(_character)


func set_slot(value: PlayerSlot) -> void:
	if value == slot:
		return
	var joined := slot == null and value != null
	slot = value
	_view.visible = slot != null
	if joined:
		_pop = 1.0
		_character.set_motion(0.0)
		_character.cheer()
	queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	_pop = maxf(_pop - delta * 4.0, 0.0)
	scale = Vector2.ONE * (1.0 + sin(_pop * PI) * 0.05)
	if slot != null:
		_character.rotation.y = sin(_time * 0.9 + index) * 0.35
	queue_redraw()


func _draw() -> void:
	var color := UiStyle.PLAYER_COLORS[index]
	var active := slot != null
	draw_style_box(UiStyle.box(UiStyle.PAPER if active else Color(1, 0.96, 0.87, 0.97), UiStyle.INK, 5, 36, 12),
		Rect2(Vector2.ZERO, size))
	var head := Rect2(14, 14, W - 28, 88)
	draw_style_box(UiStyle.box(color if active else color.lerp(Color("c9b899"), 0.55), UiStyle.INK, 4, 26), head)
	draw_circle(Vector2(72, 58), 30, UiStyle.CREAM, true, -1.0, true)
	UiStyle.player_symbol(self, Vector2(72, 58), 17, index, color)
	UiStyle.text(self, Vector2(W / 2.0 + 30, 58), tr("PLAYER_N") % (index + 1), 44, Color.WHITE, UiStyle.title_font(),
		HORIZONTAL_ALIGNMENT_CENTER, 10, UiStyle.INK)
	if active:
		UiStyle.text(self, Vector2(W / 2.0, 562), tr("LOBBY_READY"), 36, UiStyle.JADE, UiStyle.title_font())
		var set_name := PlayerManager.glyph_set(slot.device)
		var device := tr("DEVICE_KB") if slot.device < 0 else tr("DEVICE_PAD")
		var width := UiStyle.body_font().get_string_size(device, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
		UiStyle.text(self, Vector2(W / 2.0 - 70, 618), device, 24, UiStyle.MUTED)
		UiGlyph.draw(self, Vector2(W / 2.0 - 70 + width / 2.0 + 38, 618), 19, set_name, "back")
		UiStyle.text(self, Vector2(W / 2.0 - 70 + width / 2.0 + 68, 618), tr("HINT_LEAVE"), 24, UiStyle.MUTED, null,
			HORIZONTAL_ALIGNMENT_LEFT)
		return
	# empty seat: a waiting silhouette and the join prompt
	var ghost := Color(color, 0.22)
	draw_circle(Vector2(W / 2.0, 262), 62, ghost, true, -1.0, true)
	draw_style_box(UiStyle.box(ghost, Color.TRANSPARENT, 0, 78), Rect2(W / 2.0 - 82, 334, 164, 180))
	var pulse := 1.0 + sin(_time * 4.0) * 0.07
	UiGlyph.draw(self, Vector2(W / 2.0 - 46, 572), 32 * pulse, _pad_set(), "accept")
	UiGlyph.draw(self, Vector2(W / 2.0 + 46, 572), 28 * pulse, "kb", "accept")
	UiStyle.text(self, Vector2(W / 2.0, 626), tr("LOBBY_JOIN"), 28, UiStyle.INK)


func _pad_set() -> String:
	for device: int in Input.get_connected_joypads():
		if PlayerManager.slot_for(device) == null:
			return PlayerManager.glyph_set(device)
	return "ps"
