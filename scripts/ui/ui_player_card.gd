class_name UiPlayerCard extends Control
## One lobby seat: colour, symbol, the chosen cook (or two) on a little stage, and how to join.

const W := 400.0
const H := 660.0
const HOP_TIME := 0.3
## The second cook wears the colour of seat 2, in the game and here.
const PARTNER_SEAT := 1
## Where the two cooks of one person stand, either side of the middle.
const APART := 0.63

var index: int
var slot: PlayerSlot
var _character: CharacterVisual
var _partner: CharacterVisual
var _view: SubViewportContainer
var _port: SubViewport
var _disc: MeshInstance3D
var _partner_disc: MeshInstance3D
var _over: UiCanvas
var _built := Vector2i(-1, -1)
var _pop := 0.0
var _hop := 0.0
var _partner_hop := 0.0
var _time := 0.0


func _init(p_index: int) -> void:
	index = p_index
	size = Vector2(W, H)
	pivot_offset = size / 2.0


func _ready() -> void:
	_view = SubViewportContainer.new()
	_view.position = Vector2(14, 106)
	_view.size = Vector2(W - 28, 340)
	_view.stretch = true
	_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view.visible = false
	add_child(_view)
	_port = SubViewport.new()
	_port.own_world_3d = true
	_port.transparent_bg = true
	_port.msaa_3d = Viewport.MSAA_4X
	_view.add_child(_port)
	_build_stage()
	# the arrows lie over the picture
	_over = UiCanvas.new(_paint_arrows, Rect2(0, 0, W, H))
	add_child(_over)


func _build_stage() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("ffe7c4")
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var world := WorldEnvironment.new()
	world.environment = env
	_port.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 35, 0)
	sun.light_color = Color("fff0d8")
	sun.shadow_enabled = true
	_port.add_child(sun)
	var camera := Camera3D.new()
	camera.fov = 30.0
	camera.position = Vector3(0, 1.49, 4.65)
	camera.rotation_degrees = Vector3(-10, 0, 0)
	_port.add_child(camera)
	_disc = _make_disc(index, 0.72)
	_partner_disc = _make_disc(PARTNER_SEAT, 0.54)


func _make_disc(seat: int, radius: float) -> MeshInstance3D:
	var disc := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius + 0.08
	mesh.height = 0.18
	mesh.radial_segments = 48
	var material := StandardMaterial3D.new()
	material.albedo_color = UiStyle.PLAYER_COLORS[seat].lerp(UiStyle.CREAM, 0.25)
	mesh.material = material
	disc.mesh = mesh
	disc.position.y = -0.09
	_port.add_child(disc)
	return disc


func set_slot(value: PlayerSlot) -> void:
	if value == slot:
		refresh()
		return
	var joined := slot == null and value != null
	slot = value
	_view.visible = slot != null
	refresh()
	_hop = 0.0
	_partner_hop = 0.0
	if joined:
		_pop = 1.0
		_character.cheer()


## Brings the cooks on the stage up to date with the slot: a new one hops in.
func refresh() -> void:
	queue_redraw()
	_over.queue_redraw()
	var now := Vector2i(-1, -1) if slot == null else Vector2i(slot.look, slot.partner)
	if now == _built:
		return
	if now.x != _built.x:
		_character = _swap(_character, now.x, index)
		_hop = HOP_TIME
	if now.y != _built.y:
		_partner = _swap(_partner, now.y, PARTNER_SEAT)
		_partner_hop = HOP_TIME
	_built = now
	var two := _partner != null
	_disc.position.x = -APART if two else 0.0
	_disc.scale = Vector3(0.8, 1.0, 0.8) if two else Vector3.ONE
	_partner_disc.position.x = APART
	_partner_disc.visible = two
	_place()


func _swap(old: CharacterVisual, look: int, seat: int) -> CharacterVisual:
	if old != null:
		_port.remove_child(old)
		old.queue_free()
	if look < 0:
		return null
	var cook := Visuals.character(look, seat)
	_port.add_child(cook)
	cook.set_motion(0.0)
	return cook


func _place() -> void:
	var two := _partner != null
	var turn := sin(_time * 0.9 + index) * 0.3
	if _character != null:
		_character.position = Vector3(-APART if two else 0.0, sin(_hop / HOP_TIME * PI) * 0.22, 0)
		_character.rotation.y = turn
	if two:
		_partner.position = Vector3(APART, sin(_partner_hop / HOP_TIME * PI) * 0.22, 0)
		_partner.rotation.y = -turn


func _process(delta: float) -> void:
	_time += delta
	_pop = maxf(_pop - delta * 4.0, 0.0)
	_hop = maxf(_hop - delta, 0.0)
	_partner_hop = maxf(_partner_hop - delta, 0.0)
	scale = Vector2.ONE * (1.0 + sin(_pop * PI) * 0.05)
	_place()
	queue_redraw()
	_over.queue_redraw()


## Arrows either side of the person's own cook.
## With two cooks they sit lower, by the narrow legs, where they cover neither cook.
func arrow_centres() -> Array[Vector2]:
	if slot != null and slot.partner >= 0:
		return [Vector2(34, 374), Vector2(200, 374)]
	return [Vector2(34, 300), Vector2(W - 34, 300)]


func _paint_arrows(c: UiCanvas) -> void:
	if slot == null:
		return
	var nudge := absf(sin(_time * 3.0)) * 4.0
	var centres := arrow_centres()
	var r := 20.0 if slot.partner >= 0 else 28.0
	for i in 2:
		var dir := i * 2 - 1
		var at := centres[i] + Vector2(dir * nudge * (0.5 if slot.partner >= 0 else 1.0), 0)
		c.draw_circle(at + Vector2(0, 4), r, Color(0.15, 0.05, 0.02, 0.25), true, -1.0, true)
		c.draw_circle(at, r, UiStyle.MUSTARD, true, -1.0, true)
		c.draw_arc(at, r, 0.0, TAU, 40, UiStyle.INK, 4.0, true)
		var tip := PackedVector2Array([at + Vector2(dir * r * 0.55, 0), at + Vector2(-dir * r * 0.3, -r * 0.5),
			at + Vector2(-dir * r * 0.3, r * 0.5)])
		c.draw_colored_polygon(tip, UiStyle.INK)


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
		_draw_seated()
		return
	# empty seat: a waiting silhouette and the join prompt
	var ghost := Color(color, 0.22)
	draw_circle(Vector2(W / 2.0, 262), 62, ghost, true, -1.0, true)
	draw_style_box(UiStyle.box(ghost, Color.TRANSPARENT, 0, 78), Rect2(W / 2.0 - 82, 334, 164, 180))
	var pulse := 1.0 + sin(_time * 4.0) * 0.07
	UiGlyph.draw(self, Vector2(W / 2.0 - 46, 572), 32 * pulse, _pad_set(), "accept")
	UiGlyph.draw(self, Vector2(W / 2.0 + 46, 572), 28 * pulse, "kb", "accept")
	UiStyle.text(self, Vector2(W / 2.0, 626), tr("LOBBY_JOIN"), 28, UiStyle.INK)


func _draw_seated() -> void:
	var set_name := PlayerManager.glyph_set(slot.device)
	# names under the cooks
	if slot.partner >= 0:
		_name_plate(Vector2(112, 470), 172, slot.look, UiStyle.PLAYER_COLORS[index])
		_name_plate(Vector2(W - 112, 470), 172, slot.partner, UiStyle.PLAYER_COLORS[PARTNER_SEAT])
	else:
		_name_plate(Vector2(W / 2.0, 470), 260, slot.look, UiStyle.PLAYER_COLORS[index])
	_prompt(518, set_name, "sides", tr("HINT_LOOK"), UiStyle.INK, 26)
	if PlayerManager.slots.size() == 1:
		_draw_toggle(568, set_name)
	else:
		UiStyle.text(self, Vector2(W / 2.0, 568), tr("LOBBY_READY"), 36, UiStyle.JADE, UiStyle.title_font())
	var device := tr("DEVICE_KB") if slot.device < 0 else tr("DEVICE_PAD")
	_prompt(624, set_name, "back", tr("HINT_LEAVE"), UiStyle.MUTED, 22, device)


func _name_plate(at: Vector2, width: float, look: int, color: Color) -> void:
	draw_style_box(UiStyle.box(UiStyle.CREAM, color, 4, 22), Rect2(at - Vector2(width / 2.0, 23), Vector2(width, 46)))
	UiStyle.text(self, at, tr("CHEF_%d" % look), 30, UiStyle.INK, UiStyle.title_font(),
		HORIZONTAL_ALIGNMENT_CENTER, 0, UiStyle.INK, width - 20)


## A centred "[text before]  glyph  label" line.
func _prompt(y: float, set_name: String, button: String, label: String, color: Color, px: int,
		before: String = "") -> void:
	var font := UiStyle.body_font()
	var r := 17.0
	var glyph := UiGlyph.width(set_name, button, r)
	var lead := 0.0 if before.is_empty() else font.get_string_size(before, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x + 22.0
	var room := W - 36.0 - lead - glyph - 10.0
	var text := minf(font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x, room)
	var x := (W - lead - glyph - 10.0 - text) / 2.0
	if not before.is_empty():
		UiStyle.text(self, Vector2(x, y), before, px, color, font, HORIZONTAL_ALIGNMENT_LEFT)
		x += lead
	UiGlyph.draw(self, Vector2(x + glyph / 2.0, y), r, set_name, button)
	UiStyle.text(self, Vector2(x + glyph + 10.0, y), label, px, color, font, HORIZONTAL_ALIGNMENT_LEFT, 0,
		UiStyle.INK, room)


## "1 cook / 2 cooks", with the buttons that switch between them.
func _draw_toggle(y: float, set_name: String) -> void:
	var r := 17.0
	var glyph := UiGlyph.width(set_name, "updown", r)
	UiGlyph.draw(self, Vector2(18 + glyph / 2.0, y), r, set_name, "updown")
	var left := 18.0 + glyph + 10.0
	var each := (W - 16.0 - left - 6.0) / 2.0
	for i in 2:
		var on := (i == 1) == (slot.partner >= 0)
		var rect := Rect2(left + i * (each + 6.0), y - 24, each, 48)
		draw_style_box(UiStyle.box(UiStyle.MUSTARD if on else Color("eadfc2"), UiStyle.INK if on else Color("bba981"),
			4 if on else 2, 20), rect)
		UiStyle.text(self, rect.get_center(), tr("LOBBY_TWO" if i == 1 else "LOBBY_ONE"), 24,
			UiStyle.INK if on else UiStyle.MUTED, UiStyle.heavy_font(), HORIZONTAL_ALIGNMENT_CENTER, 0,
			UiStyle.INK, each - 12)


func _pad_set() -> String:
	for device: int in Input.get_connected_joypads():
		if PlayerManager.slot_for(device) == null:
			return PlayerManager.glyph_set(device)
	return "ps"
