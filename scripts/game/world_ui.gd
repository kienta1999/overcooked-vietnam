class_name WorldUI extends Node3D
## Billboarded progress bar and status icon floating above a station, plus the
## shared target frame and count label. Textures are generated once.

enum Icon { NONE, DONE, WARNING, BURNT }

const WORK := Color("5fdc6e")
const HOT := Color("ffb02e")
const DANGER := Color("ff4438")
const BAR_W: int = 128
const BAR_H: int = 24
const PIXEL: float = 0.0068
const ICON_PIXEL: float = 0.0072

static var _textures: Dictionary = {}

var _back: Sprite3D
var _fill: Sprite3D
var _icon: Sprite3D
var _shown_px: int = -1
var _shown_icon: Icon = Icon.NONE


func _init() -> void:
	_back = _sprite(_texture("back"), PIXEL, 10)
	_fill = _sprite(_texture("fill"), PIXEL, 11)
	_fill.region_enabled = true
	_fill.region_rect = Rect2(0, 0, BAR_W - 8, BAR_H - 8)
	_icon = _sprite(_texture("done"), ICON_PIXEL, 12)
	# Above the bar, in billboard pixel space.
	_icon.offset = Vector2(0, 46)
	clear()


func clear() -> void:
	_back.visible = false
	_fill.visible = false
	_icon.visible = false
	_shown_icon = Icon.NONE
	_shown_px = -1


## value in 0..1, or negative to hide the bar. reset_icon also hides the icon.
func show_bar(value: float, color: Color, reset_icon: bool = true) -> void:
	if reset_icon:
		_icon.visible = false
		_shown_icon = Icon.NONE
	var on: bool = value >= 0.0
	_back.visible = on
	_fill.visible = on
	if not on:
		return
	_fill.modulate = color
	var full: int = BAR_W - 8
	var px: int = clampi(roundi(full * value), 1, full)
	if px == _shown_px:
		return
	_shown_px = px
	_fill.region_rect = Rect2(0, 0, px, BAR_H - 8)
	_fill.offset = Vector2((px - full) / 2.0, 0)


func show_icon(icon: Icon, clock: float) -> void:
	if icon != _shown_icon:
		_shown_icon = icon
		_icon.visible = icon != Icon.NONE
		if icon != Icon.NONE:
			_icon.texture = _texture(["", "done", "warning", "burnt"][icon])
	if icon == Icon.WARNING:
		# Blink and throb so it reads across the room.
		var beat: float = fmod(clock * 4.0, 1.0)
		_icon.pixel_size = ICON_PIXEL * (1.25 - 0.25 * beat)
		_icon.modulate.a = 1.0 if beat < 0.7 else 0.35
	elif icon == Icon.BURNT:
		_back.visible = false
		_fill.visible = false
		_icon.pixel_size = ICON_PIXEL
		_icon.modulate.a = 1.0
	else:
		_icon.pixel_size = ICON_PIXEL
		_icon.modulate.a = 1.0


func current_icon() -> Icon:
	return _shown_icon


static func make_label() -> Label3D:
	var l := Label3D.new()
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.font_size = 64
	l.outline_size = 18
	l.pixel_size = 0.005
	l.render_priority = 14
	l.outline_render_priority = 13
	return l


## Flat square outline that marks the targeted station.
static func make_frame(color: Color, size: float) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var o: float = size / 2.0
	var i: float = o - 0.07
	var outer: Array[Vector3] = [Vector3(-o, 0, -o), Vector3(o, 0, -o), Vector3(o, 0, o), Vector3(-o, 0, o)]
	var inner: Array[Vector3] = [Vector3(-i, 0, -i), Vector3(i, 0, -i), Vector3(i, 0, i), Vector3(-i, 0, i)]
	for k: int in 4:
		var n: int = (k + 1) % 4
		for v: Vector3 in [outer[k], outer[n], inner[n], outer[k], inner[n], inner[k]]:
			st.set_normal(Vector3.UP)
			st.add_vertex(v)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = color.lightened(0.15)
	mat.emission_enabled = true
	mat.emission = color
	st.set_material(mat)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


func _sprite(tex: Texture2D, pixel: float, priority: int) -> Sprite3D:
	var s := Sprite3D.new()
	s.texture = tex
	s.pixel_size = pixel
	s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	s.no_depth_test = true
	s.render_priority = priority
	s.shaded = false
	add_child(s)
	return s


static func _texture(kind: String) -> Texture2D:
	if _textures.has(kind):
		return _textures[kind]
	var img: Image
	match kind:
		"back":
			img = _pill(BAR_W, BAR_H, Color(0.08, 0.07, 0.09, 0.92), Color.WHITE, 3)
		"fill":
			img = _pill(BAR_W - 8, BAR_H - 8, Color.WHITE, Color.WHITE, 0)
		"done":
			img = _disc(Color("2fb84a"))
			_stroke(img, Vector2(17, 33), Vector2(28, 44), 5.0, Color.WHITE)
			_stroke(img, Vector2(28, 44), Vector2(47, 21), 5.0, Color.WHITE)
		"warning":
			img = _triangle()
			_stroke(img, Vector2(32, 22), Vector2(32, 39), 4.5, Color("3a1200"))
			_stroke(img, Vector2(32, 49), Vector2(32, 49), 5.0, Color("3a1200"))
		"burnt":
			img = _disc(Color("2a2024"))
			_stroke(img, Vector2(21, 21), Vector2(43, 43), 5.5, DANGER)
			_stroke(img, Vector2(43, 21), Vector2(21, 43), 5.5, DANGER)
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_textures[kind] = tex
	return tex


static func _pill(w: int, h: int, fill: Color, border: Color, thick: int) -> Image:
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	var r: float = h / 2.0
	for y: int in h:
		for x: int in w:
			var p := Vector2(x + 0.5, y + 0.5)
			var d: float = p.distance_to(Vector2(clampf(p.x, r, w - r), r))
			if d <= r - thick:
				img.set_pixel(x, y, fill)
			elif d <= r:
				img.set_pixel(x, y, border)
	return img


static func _disc(color: Color) -> Image:
	var img := Image.create_empty(64, 64, false, Image.FORMAT_RGBA8)
	for y: int in 64:
		for x: int in 64:
			var d: float = Vector2(x + 0.5, y + 0.5).distance_to(Vector2(32, 32))
			if d <= 31.0:
				img.set_pixel(x, y, color if d <= 26.0 else Color.WHITE)
	return img


static func _triangle() -> Image:
	var img := Image.create_empty(64, 64, false, Image.FORMAT_RGBA8)
	for y: int in range(3, 61):
		var half: float = (y - 3) / 57.0 * 31.0
		for x: int in 64:
			var dx: float = absf(x + 0.5 - 32.0)
			if dx <= half:
				img.set_pixel(x, y, Color("3a1200") if dx > half - 4.0 or y > 56 else Color("ffd21f"))
	return img


static func _stroke(img: Image, a: Vector2, b: Vector2, radius: float, color: Color) -> void:
	for y: int in 64:
		for x: int in 64:
			var p := Vector2(x + 0.5, y + 0.5)
			if p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b) if a != b else a) <= radius:
				img.set_pixel(x, y, color)
