class_name UiGlyph extends RefCounted
## Self-drawn button prompts. Buttons: accept, back, interact, start, move, switch, and the two
## directions of a d-pad: sides (left / right) and updown.

const KB_LABELS := {"accept": "J", "back": "L", "interact": "K", "start": "Enter", "move": "WASD", "pause": "Esc",
	"switch": "Q"}
## The two keys of a direction pair, drawn as two caps side by side.
const KB_PAIRS := {"sides": ["A", "D"], "updown": ["W", "S"]}
const SHOULDER := {"ps": "L1", "xbox": "LB"}
const XBOX := {"accept": ["A", Color("2f9461")], "back": ["B", Color("c93a2a")], "interact": ["X", Color("2b74b8")]}


static func width(set_name: String, button: String, r: float) -> float:
	if set_name == "kb" and KB_PAIRS.has(button):
		return r * 4.2
	if button == "switch" and set_name != "kb":
		return r * 2.8
	if set_name == "kb":
		var label: String = KB_LABELS.get(button, "?")
		return maxf(r * 2.0, UiStyle.heavy_font().get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1,
			int(r * 1.05)).x + r)
	if (button == "start" or button == "pause"):
		return r * 2.4
	return r * 2.0


static func draw(ci: CanvasItem, center: Vector2, r: float, set_name: String, button: String) -> void:
	if set_name == "kb" and KB_PAIRS.has(button):
		for i in 2:
			var at := center + Vector2((i * 2 - 1) * r * 1.1, 0)
			ci.draw_style_box(UiStyle.box(UiStyle.PAPER, UiStyle.INK, 3, int(r * 0.45), 3),
				Rect2(at - Vector2(r, r), Vector2(r, r) * 2.0))
			UiStyle.text(ci, at, KB_PAIRS[button][i], int(r * 1.05), UiStyle.INK, UiStyle.heavy_font())
		return
	if button == "switch" and set_name != "kb":
		# a shoulder button: wide, with a rounded top
		var style := UiStyle.box(Color("2e2a33"), UiStyle.CREAM, maxi(2, int(r * 0.12)), int(r * 0.35), 3)
		style.corner_radius_top_left = int(r * 0.85)
		style.corner_radius_top_right = int(r * 0.85)
		ci.draw_style_box(style, Rect2(center - Vector2(r * 1.4, r * 0.82), Vector2(r * 2.8, r * 1.64)))
		UiStyle.text(ci, center, SHOULDER.get(set_name, "LB"), int(r * 1.05), Color.WHITE, UiStyle.heavy_font())
		return
	if set_name == "kb":
		var w := width(set_name, button, r)
		var rect := Rect2(center - Vector2(w / 2.0, r), Vector2(w, r * 2.0))
		ci.draw_style_box(UiStyle.box(UiStyle.PAPER, UiStyle.INK, 3, int(r * 0.45), 3), rect)
		UiStyle.text(ci, center, KB_LABELS.get(button, "?"), int(r * 1.05), UiStyle.INK, UiStyle.heavy_font())
		return
	if button == "sides" or button == "updown":
		# two arrowheads pointing the two ways the d-pad goes here
		_disc(ci, center, r, Color("2e2a33"))
		for i in 2:
			var dir := Vector2(i * 2 - 1, 0) if button == "sides" else Vector2(0, i * 2 - 1)
			var side := dir.orthogonal()
			ci.draw_colored_polygon(PackedVector2Array([center + dir * r * 0.86, center + dir * r * 0.16 + side * r * 0.52,
				center + dir * r * 0.16 - side * r * 0.52]), UiStyle.CREAM)
		return
	if button == "move":
		_disc(ci, center, r, UiStyle.INK)
		ci.draw_circle(center, r * 0.5, UiStyle.CREAM, true, -1.0, true)
		for i in 4:
			var dir := Vector2.from_angle(i * PI / 2.0)
			var side := dir.orthogonal()
			ci.draw_colored_polygon(PackedVector2Array([center + dir * r * 0.92, center + dir * r * 0.62 + side * r * 0.22,
				center + dir * r * 0.62 - side * r * 0.22]), UiStyle.CREAM)
		return
	if button == "start" or button == "pause":
		var rect := Rect2(center - Vector2(r * 1.2, r * 0.7), Vector2(r * 2.4, r * 1.4))
		ci.draw_style_box(UiStyle.box(UiStyle.INK, UiStyle.CREAM, 3, int(r * 0.7)), rect)
		for i in 3:
			var y := center.y + (i - 1) * r * 0.32
			ci.draw_line(Vector2(center.x - r * 0.45, y), Vector2(center.x + r * 0.45, y), UiStyle.CREAM, r * 0.14, true)
		return
	if set_name == "xbox":
		var info: Array = XBOX.get(button, ["?", UiStyle.INK])
		_disc(ci, center, r, info[1])
		UiStyle.text(ci, center, info[0], int(r * 1.25), Color.WHITE, UiStyle.heavy_font())
		return
	_disc(ci, center, r, Color("2e2a33"))
	var s := r * 0.46
	var line := maxf(2.5, r * 0.17)
	match button:
		"accept":
			var c := Color("8fc4ff")
			ci.draw_line(center + Vector2(-s, -s), center + Vector2(s, s), c, line, true)
			ci.draw_line(center + Vector2(-s, s), center + Vector2(s, -s), c, line, true)
		"back":
			ci.draw_arc(center, s * 1.1, 0.0, TAU, 32, Color("ff8f86"), line, true)
		"interact":
			ci.draw_rect(Rect2(center - Vector2(s, s), Vector2(s, s) * 2.0), Color("f3a6d8"), false, line)
		_:
			ci.draw_polyline(PackedVector2Array([center + Vector2(0, -s * 1.2), center + Vector2(s * 1.1, s * 0.75),
				center + Vector2(-s * 1.1, s * 0.75), center + Vector2(0, -s * 1.2)]), Color("8be0b4"), line, true)


static func _disc(ci: CanvasItem, center: Vector2, r: float, color: Color) -> void:
	ci.draw_circle(center + Vector2(0, 2), r, Color(0, 0, 0, 0.25), true, -1.0, true)
	ci.draw_circle(center, r, color, true, -1.0, true)
	ci.draw_arc(center, r, 0.0, TAU, 40, UiStyle.CREAM, maxf(2.0, r * 0.1), true)
