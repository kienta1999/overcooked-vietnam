class_name UiStyle extends RefCounted
## Palette, fonts, theme and small drawing helpers shared by every screen.
## Look: Vietnamese street signs and enamel kitchen ware.

const INK := Color("3b1f1a")
const CREAM := Color("fff3d6")
const PAPER := Color("fffaea")
const CHILI := Color("c93a2a")
const CHILI_DARK := Color("8f241b")
const JADE := Color("1f7a63")
const JADE_DARK := Color("14523f")
const MUSTARD := Color("eeb032")
const CLAY := Color("d9774a")
const MUTED := Color("8a6a55")

const PLAYER_COLORS: Array[Color] = [Color("d8432f"), Color("2b74b8"), Color("e9a414"), Color("2f9461")]

## Languages with their own fonts in assets/fonts/intl (tools/fonts/subset.py).
const INTL: Array[String] = ["zh", "ja", "ko", "th"]

static var _fonts: Dictionary = {}
static var _theme: Theme


static func body_font() -> Font:
	return _font("res://assets/fonts/BeVietnamPro-Bold.ttf")


static func soft_font() -> Font:
	return _font("res://assets/fonts/BeVietnamPro-Medium.ttf")


static func heavy_font() -> Font:
	return _font("res://assets/fonts/BeVietnamPro-ExtraBold.ttf")


## Chunky display face for titles and numbers.
static func title_font() -> Font:
	if not _fonts.has("title"):
		var variation := FontVariation.new()
		variation.base_font = _font("res://assets/fonts/Baloo2.ttf")
		variation.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 800}
		_fonts["title"] = variation
	return _fonts["title"]


## The Latin fonts have no Chinese, Japanese, Korean or Thai letters. Those come from fallbacks, the
## current language first: Chinese and Japanese share characters that are drawn differently.
static func use_language(code: String) -> void:
	var order: Array[String] = [code]
	for other: String in INTL:
		if other != code:
			order.append(other)
	for face: String in ["soft", "body", "title"]:
		var fonts: Array[Font] = []
		for lang: String in order:
			if lang in INTL:
				fonts.append(_font("res://assets/fonts/intl/%s_%s.ttf" % [lang, face]))
				if face == "title":  # the display fonts lack a few characters
					fonts.append(_font("res://assets/fonts/intl/%s_body.ttf" % lang))
		match face:
			"soft":
				soft_font().fallbacks = fonts
			"body":
				body_font().fallbacks = fonts
				heavy_font().fallbacks = fonts
			"title":
				title_font().fallbacks = fonts


static func _font(path: String) -> Font:
	if not _fonts.has(path):
		_fonts[path] = load(path) if ResourceLoader.exists(path) else ThemeDB.fallback_font
	return _fonts[path]


static func box(fill: Color, border: Color, width: int = 4, radius: int = 22, shadow: int = 0) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(width)
	style.set_corner_radius_all(radius)
	style.corner_detail = 12
	style.anti_aliasing = true
	if shadow > 0:
		style.shadow_color = Color(0.15, 0.05, 0.02, 0.28)
		style.shadow_size = shadow
		style.shadow_offset = Vector2(0, shadow * 0.7)
	return style


static func theme() -> Theme:
	if _theme != null:
		return _theme
	_theme = Theme.new()
	_theme.default_font = body_font()
	_theme.default_font_size = 30
	_theme.set_color("font_color", "Label", INK)
	for state: String in ["normal", "hover", "pressed", "disabled", "hover_pressed"]:
		var fill := PAPER
		var edge := INK
		if state == "hover":
			fill = Color("fff0c4")
		elif state == "pressed" or state == "hover_pressed":
			fill = MUSTARD
		elif state == "disabled":
			fill = Color("e6d9bd")
			edge = MUTED
		var style := box(fill, edge, 4, 26, 6)
		style.content_margin_left = 36
		style.content_margin_right = 36
		style.content_margin_top = 10
		style.content_margin_bottom = 12
		_theme.set_stylebox(state, "Button", style)
	var focus := box(Color.TRANSPARENT, CHILI, 8, 34)
	focus.draw_center = false
	focus.set_expand_margin_all(9)
	_theme.set_stylebox("focus", "Button", focus)
	_theme.set_font("font", "Button", title_font())
	_theme.set_font_size("font_size", "Button", 40)
	for color: String in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color",
			"font_hover_pressed_color"]:
		_theme.set_color(color, "Button", INK)
	_theme.set_color("font_disabled_color", "Button", MUTED)
	_theme.set_stylebox("panel", "PanelContainer", box(CREAM, INK, 5, 34, 10))
	_theme.set_stylebox("panel", "Panel", box(CREAM, INK, 5, 34, 10))
	return _theme


## Enamel sign: coloured plate with a double rim and four rivets.
static func plate(ci: CanvasItem, rect: Rect2, fill: Color, rim: Color = CREAM, radius: int = 36,
		rivets: bool = true) -> void:
	ci.draw_style_box(box(fill, INK, 5, radius, 10), rect)
	ci.draw_style_box(_rim(rim, radius - 10), rect.grow(-13))
	if rivets:
		for x: float in [rect.position.x + 34, rect.end.x - 34]:
			for y: float in [rect.position.y + 34, rect.end.y - 34]:
				ci.draw_circle(Vector2(x, y), 7.0, INK, true, -1.0, true)
				ci.draw_circle(Vector2(x - 1, y - 2), 4.5, rim, true, -1.0, true)


static func _rim(color: Color, radius: int) -> StyleBoxFlat:
	var style := box(Color.TRANSPARENT, color, 4, radius)
	style.draw_center = false
	return style


## Text centred on `center` (or left / right aligned from it), with optional outline.
static func text(ci: CanvasItem, center: Vector2, value: String, size: int, color: Color = INK,
		font: Font = null, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER,
		outline: int = 0, outline_color: Color = INK, max_width: float = 0.0) -> float:
	var face := font if font != null else body_font()
	var px := size
	var width := face.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	while max_width > 0.0 and width > max_width and px > 18:
		px -= 2
		width = face.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var pos := center
	if align == HORIZONTAL_ALIGNMENT_CENTER:
		pos.x -= width / 2.0
	elif align == HORIZONTAL_ALIGNMENT_RIGHT:
		pos.x -= width
	pos.y += (face.get_ascent(px) - face.get_descent(px)) / 2.0
	if outline > 0:
		ci.draw_string_outline(face, pos, value, HORIZONTAL_ALIGNMENT_LEFT, -1, px, outline, outline_color)
	ci.draw_string(face, pos, value, HORIZONTAL_ALIGNMENT_LEFT, -1, px, color)
	return width


static func star(ci: CanvasItem, center: Vector2, radius: float, filled: bool) -> void:
	var points := PackedVector2Array()
	for i in 10:
		var r := radius if i % 2 == 0 else radius * 0.5
		points.append(center + Vector2.from_angle(-PI / 2.0 + i * PI / 5.0) * r)
	ci.draw_colored_polygon(points, MUSTARD if filled else Color("d8c8a6"))
	points.append(points[0])
	ci.draw_polyline(points, INK if filled else MUTED, maxf(3.0, radius * 0.09), true)


## Per-player shape so seats differ without relying on colour: circle, triangle, square, diamond.
static func player_symbol(ci: CanvasItem, center: Vector2, r: float, index: int, color: Color) -> void:
	match index:
		0:
			ci.draw_circle(center, r, color, true, -1.0, true)
		1:
			ci.draw_colored_polygon(PackedVector2Array([center + Vector2(0, -r * 1.15),
				center + Vector2(r * 1.1, r * 0.8), center + Vector2(-r * 1.1, r * 0.8)]), color)
		2:
			ci.draw_rect(Rect2(center - Vector2(r, r) * 0.9, Vector2(r, r) * 1.8), color)
		_:
			ci.draw_colored_polygon(PackedVector2Array([center + Vector2(0, -r * 1.2), center + Vector2(r * 1.2, 0),
				center + Vector2(0, r * 1.2), center + Vector2(-r * 1.2, 0)]), color)
