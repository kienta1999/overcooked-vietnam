class_name UiBackdrop extends Control
## Hand-drawn evening pavement: shophouses, awnings, paper lanterns, low tables and stools.

var dim := 0.0
var _time := 0.0

const HOUSES: Array[Color] = [Color("e9b04a"), Color("4f9a83"), Color("d9774a"), Color("f0d9a8"), Color("7fb0a4"),
	Color("cf5b46")]


func _init(p_dim: float = 0.0) -> void:
	dim = p_dim
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	var w := size.x
	var h := size.y
	var ground := h - 250.0
	# sky in soft bands
	for i in 24:
		var f := i / 23.0
		draw_rect(Rect2(0, f * ground - 2, w, ground / 23.0 + 4), Color("f2a25c").lerp(Color("ffe4ae"), f))
	draw_circle(Vector2(w * 0.82, 210), 90, Color("fff0c2"), true, -1.0, true)
	# far roofs
	var x := -40.0
	var i := 0
	while x < w:
		var top := ground - 470.0 - float((i * 73) % 130)
		draw_rect(Rect2(x, top, 190, ground - top), Color("e59a63"))
		draw_rect(Rect2(x + 60, top - 46, 46, 46), Color("e59a63"))
		x += 215.0
		i += 1
	# shophouses
	x = -30.0
	i = 0
	while x < w:
		var hw := 270.0 + float((i * 47) % 70)
		_house(x, ground, hw, 360.0 + float((i * 97) % 150), HOUSES[i % HOUSES.size()], i)
		x += hw + 8.0
		i += 1
	# pavement
	draw_rect(Rect2(0, ground, w, h - ground), Color("b98565"))
	draw_rect(Rect2(0, ground, w, 16), Color("8d5f47"))
	var row := 0
	var y := ground + 16.0
	while y < h:
		var step := 74.0 + row * 14.0
		var tx := -fmod(row * 41.0, step)
		while tx < w:
			draw_rect(Rect2(tx + 3, y + 3, step - 6, 56.0 + row * 8.0), Color("c69373"))
			tx += step
		y += 60.0 + row * 8.0
		row += 1
	_table(Vector2(w * 0.11, h - 80))
	_table(Vector2(w * 0.89, h - 90))
	_wire(Vector2(-20, 60), Vector2(w * 0.5, 34), 5, 70.0)
	_wire(Vector2(w * 0.5, 34), Vector2(w + 20, 80), 5, 62.0)
	if dim > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.2, 0.09, 0.07, dim))


func _house(x: float, ground: float, w: float, height: float, color: Color, index: int) -> void:
	var top := ground - height
	draw_rect(Rect2(x, top, w, height), color)
	draw_rect(Rect2(x - 6, top - 14, w + 12, 20), color.darkened(0.3))
	var shade := color.darkened(0.45)
	for k in 2:
		var wx := x + 34 + k * (w - 68 - 78)
		draw_style_box(UiStyle.box(shade, UiStyle.CREAM, 6, 38), Rect2(wx, top + 46, 78, 112))
		draw_line(Vector2(wx + 39, top + 54), Vector2(wx + 39, top + 152), UiStyle.CREAM, 4)
		draw_rect(Rect2(wx - 8, top + 158, 94, 10), color.darkened(0.3))
	# sign board with painted stripes, no lettering
	var board := Rect2(x + 30, ground - 210, w - 60, 46)
	draw_style_box(UiStyle.box(UiStyle.JADE if index % 2 == 0 else UiStyle.CHILI, UiStyle.CREAM, 4, 8), board)
	var bx := board.position.x + 24
	var n := 0
	while bx < board.end.x - 50:
		var bw := 22.0 + float((n * 31 + index * 17) % 34)
		draw_rect(Rect2(bx, board.position.y + 18, bw, 10), UiStyle.CREAM)
		bx += bw + 12
		n += 1
	# doorway and awning
	draw_rect(Rect2(x + 40, ground - 140, w - 80, 140), shade.darkened(0.2))
	draw_rect(Rect2(x + 52, ground - 128, w - 104, 128), Color("ffcf73").darkened(0.12))
	var stripe := (w - 20) / 7.0
	for s in 7:
		var c := UiStyle.CHILI if (s + index) % 2 == 0 else UiStyle.CREAM
		var sx := x + 10 + s * stripe
		draw_colored_polygon(PackedVector2Array([Vector2(sx + 8, ground - 158), Vector2(sx + stripe + 8, ground - 158),
			Vector2(sx + stripe, ground - 112), Vector2(sx, ground - 112)]), c)
		draw_circle(Vector2(sx + stripe / 2.0, ground - 112), stripe / 2.0, c, true, -1.0, true)


func _table(at: Vector2) -> void:
	for side: float in [-1.0, 1.0]:
		var s := at + Vector2(side * 132, 12)
		var red := Color("c93a2a")
		draw_colored_polygon(PackedVector2Array([s + Vector2(-34, -44), s + Vector2(34, -44), s + Vector2(46, 34),
			s + Vector2(28, 34), s + Vector2(18, -10), s + Vector2(-18, -10), s + Vector2(-28, 34), s + Vector2(-46, 34)]), red)
		draw_style_box(UiStyle.box(red.lightened(0.12), red.darkened(0.35), 3, 8), Rect2(s + Vector2(-42, -56), Vector2(84, 18)))
	for leg: float in [-62.0, 62.0]:
		draw_line(at + Vector2(leg, -60), at + Vector2(leg * 1.15, 40), Color("5c6a70"), 12, true)
	draw_style_box(UiStyle.box(Color("cfd8d6"), Color("5c6a70"), 4, 10), Rect2(at + Vector2(-92, -78), Vector2(184, 24)))
	var bowl := at + Vector2(0, -108)
	draw_colored_polygon(_half_ellipse(bowl, 48, 36), UiStyle.PAPER)
	draw_line(bowl + Vector2(-48, 0), bowl + Vector2(48, 0), UiStyle.JADE, 8, true)
	for k in 3:
		var pts := PackedVector2Array()
		for j in 14:
			pts.append(bowl + Vector2((k - 1) * 24 + sin(j * 0.55 - _time * 2.4 + k) * 7, -10 - j * 6))
		draw_polyline(pts, Color(1, 0.98, 0.92, 0.55), 6, true)


func _half_ellipse(c: Vector2, rx: float, ry: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for k in 17:
		var a := PI * k / 16.0
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	return pts


func _wire(a: Vector2, b: Vector2, count: int, sag: float) -> void:
	var pts := PackedVector2Array()
	for k in 33:
		var f := k / 32.0
		pts.append(a.lerp(b, f) + Vector2(0, sin(f * PI) * sag))
	draw_polyline(pts, UiStyle.INK, 3, true)
	for k in count:
		var f := (k + 0.5) / count
		var hook := a.lerp(b, f) + Vector2(0, sin(f * PI) * sag)
		draw_set_transform(hook, sin(_time * 1.3 + k * 1.7) * 0.09)
		var color: Color = [UiStyle.CHILI, UiStyle.MUSTARD, UiStyle.JADE][k % 3]
		draw_line(Vector2.ZERO, Vector2(0, 14), UiStyle.INK, 3)
		draw_style_box(UiStyle.box(color, color.darkened(0.35), 3, 30), Rect2(-30, 16, 60, 68))
		for rib: float in [-13.0, 0.0, 13.0]:
			draw_line(Vector2(rib, 20), Vector2(rib, 80), color.lightened(0.25), 3, true)
		draw_rect(Rect2(-16, 10, 32, 10), UiStyle.INK)
		draw_rect(Rect2(-16, 80, 32, 9), UiStyle.INK)
		draw_line(Vector2(0, 89), Vector2(0, 112), UiStyle.MUSTARD, 5)
		draw_set_transform(Vector2.ZERO, 0.0)
