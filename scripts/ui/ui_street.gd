class_name UiStreet extends Control
## The scrolling scenery behind the level cards: city blocks tinted per region, a river,
## the winding road, a small landmark beside every shop and the region signposts.
## Drawn once; the parent moves it. It overhangs the street so wide windows stay covered.

const SPILL := Vector2(1000, 500)
const VIEW_H := 1080.0

var _ids: Array[String]
var _spots: Array[Vector2]
var _signs: Array[Dictionary]
var _world_w: float


func _init(ids: Array[String], spots: Array[Vector2], signs: Array[Dictionary], world_w: float) -> void:
	_ids = ids
	_spots = spots
	_signs = signs
	_world_w = world_w
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# a Control is culled by its own rectangle, so it has to span everything it draws
	position = -SPILL
	size = Vector2(world_w, VIEW_H) + SPILL * 2.0


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED:
		queue_redraw()


func _draw() -> void:
	draw_set_transform(SPILL)  # everything below is in street coordinates
	_blocks()
	_river()
	_road()
	for i in _ids.size():
		var cx := _spots[i].x + UiLevelCard.W / 2.0
		# the free space is above a low card and below a high one
		var low := _spots[i].y > UiLevelSelect.CARD_Y_HIGH
		_landmark(_ids[i], Vector2(cx, 258.0 if low else 746.0))
	for info: Dictionary in _signs:
		_signpost(info.x, info.boards)


## Ground colours: [zone start x, ground, block, block edge]
func _zones() -> Array:
	var out: Array = [[-INF, Color("f3e0b5"), Color("ead29d"), Color("dcbc80"), Color("bcd39a")]]
	var looks := {"REGION_NORTH": [Color("dde6d3"), Color("c6d6c0"), Color("a9bea6")],
		"REGION_CENTRAL": [Color("f8dca6"), Color("f0c57c"), Color("d9a75c")],
		"REGION_SOUTH": [Color("e4d0dc"), Color("d3b4cc"), Color("b692b0")],
		# night has fallen where the street ends
		"SELECT_FINALE": [Color("4b3d63"), Color("5a4a73"), Color("382c4d"), Color("46604f")]}
	for info: Dictionary in _signs:
		for board: Array in info.boards:
			if looks.has(board[0]):
				var look: Array = looks[board[0]]
				out.append([info.x, look[0], look[1], look[2], look[3] if look.size() > 3 else Color("bcd39a")])
	return out


func _zone(zones: Array, x: float) -> Array:
	var found: Array = zones[0]
	for z: Array in zones:
		if x >= float(z[0]):
			found = z
	return found


func _blocks() -> void:
	var zones := _zones()
	var end := _world_w + SPILL.x
	for i in zones.size():
		var from := maxf(float(zones[i][0]), -SPILL.x)
		var to := float(zones[i + 1][0]) if i + 1 < zones.size() else end
		draw_rect(Rect2(from, -SPILL.y, to - from, VIEW_H + SPILL.y * 2.0), zones[i][1])
	var row := 0
	var y := -SPILL.y
	while y < VIEW_H + SPILL.y:
		var x := -SPILL.x - (row % 2) * 90.0
		var i := 0
		while x < end:
			var w := 150.0 + float((i * 53 + row * 31) % 110)
			var look := _zone(zones, x + w / 2.0)
			var green := (i * 7 + row * 3) % 9 == 0
			draw_style_box(UiStyle.box(look[4] if green else look[2], look[3], 3, 18), Rect2(x, y, w, 132))
			x += w + 26.0
			i += 1
		y += 158.0
		row += 1


func _river() -> void:
	var river := PackedVector2Array()
	var x := -SPILL.x
	while x <= _world_w + SPILL.x:
		river.append(Vector2(x, VIEW_H - 205 + sin(x * 0.0071) * 36))
		x += 40.0
	draw_polyline(river, Color("7fb8b2"), 104, true)
	draw_polyline(river, Color("9acfc8"), 66, true)


func _road() -> void:
	var anchors: Array[Vector2] = [Vector2(-SPILL.x, 700)]
	for spot: Vector2 in _spots:
		anchors.append(spot + Vector2(UiLevelCard.W / 2.0, UiLevelCard.H / 2.0 + UiLevelSelect.ROAD_DROP))
	anchors.append(Vector2(_world_w + SPILL.x, 560))
	var path := PackedVector2Array()
	for i in anchors.size() - 1:
		for k in 16:
			var f := k / 16.0
			path.append(Vector2(lerpf(anchors[i].x, anchors[i + 1].x, f),
				lerpf(anchors[i].y, anchors[i + 1].y, smoothstep(0.0, 1.0, f))))
	draw_polyline(path, Color("8d6a55"), 84, true)
	draw_polyline(path, Color("b9957a"), 66, true)
	for i in range(0, path.size() - 2, 4):
		draw_line(path[i], path[i + 2], UiStyle.CREAM, 7, true)


func _signpost(x: float, boards: Array) -> void:
	var top := 392.0
	var foot := 742.0
	draw_line(Vector2(x, top), Vector2(x, foot), UiStyle.INK, 22, true)
	draw_line(Vector2(x, top), Vector2(x, foot), Color("a9714a"), 13, true)
	draw_style_box(UiStyle.box(Color("c9a27e"), UiStyle.INK, 4, 10), Rect2(x - 44, foot - 14, 88, 34))
	draw_circle(Vector2(x, top - 8), 17, UiStyle.MUSTARD, true, -1.0, true)
	draw_arc(Vector2(x, top - 8), 17, 0, TAU, 24, UiStyle.INK, 4, true)
	var y := top + 14.0
	for i in boards.size():
		var big: bool = i == 0
		var rect := Rect2(x - 119, y, 238, 92 if big else 76)
		UiStyle.plate(self, rect, boards[i][1], UiStyle.CREAM, 26, false)
		UiStyle.text(self, rect.get_center(), tr(boards[i][0]), 44 if big else 36, UiStyle.CREAM,
			UiStyle.title_font(), HORIZONTAL_ALIGNMENT_CENTER, 8, UiStyle.INK, 200)
		y += rect.size.y + 14.0


# ------------------------------------------------------------------ landmarks, about 240 x 130

func _landmark(id: String, at: Vector2) -> void:
	match id:
		"pho_sang": _bowl(at)
		"xe_banh_mi": _cart(at)
		"cho_dem": _night_market(at)
		"pho_den_long": _lanterns(at)
		"mua_mua": _rain(at)
		"ha_noi": _tube_houses(at)
		"hue": _citadel(at)
		"da_nang": _beach(at)
		"hoi_an": _boat(at)
		"sai_gon": _skyline(at)
		"chan_tinh": _feast(at)


func _outline(points: PackedVector2Array, fill: Color, width: float = 4.0) -> void:
	draw_colored_polygon(points, fill)
	var loop := points.duplicate()
	loop.append(points[0])
	draw_polyline(loop, UiStyle.INK, width, true)


func _rect(rect: Rect2, fill: Color, radius: int = 8) -> void:
	draw_style_box(UiStyle.box(fill, UiStyle.INK, 4, radius), rect)


func _disc(at: Vector2, r: float, fill: Color) -> void:
	draw_circle(at, r, fill, true, -1.0, true)
	draw_arc(at, r, 0, TAU, 32, UiStyle.INK, 4, true)


func _arc_points(c: Vector2, rx: float, ry: float, from: float, to: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for k in 17:
		var a := lerpf(from, to, k / 16.0)
		out.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	return out


func _bowl(at: Vector2) -> void:
	for k in 3:
		var pts := PackedVector2Array()
		for j in 10:
			pts.append(at + Vector2((k - 1) * 34 + sin(j * 0.7 + k) * 7, -4 - j * 6))
		draw_polyline(pts, Color("fffaea"), 8, true)
	_outline(_arc_points(at + Vector2(0, 6), 84, 56, 0.0, PI), UiStyle.PAPER)
	draw_line(at + Vector2(-70, 28), at + Vector2(70, 28), UiStyle.CHILI, 9, true)
	draw_line(at + Vector2(20, -2), at + Vector2(104, -40), Color("8d5f47"), 7, true)
	draw_line(at + Vector2(40, 2), at + Vector2(116, -24), Color("8d5f47"), 7, true)


func _cart(at: Vector2) -> void:
	_rect(Rect2(at + Vector2(-80, -14), Vector2(160, 58)), UiStyle.JADE)
	_rect(Rect2(at + Vector2(-66, -44), Vector2(132, 30)), Color("cfe8e2"), 4)
	for i in 3:
		draw_line(at + Vector2(-44 + i * 40, -24), at + Vector2(-18 + i * 40, -34), Color("d99a3d"), 13, true)
	_outline(PackedVector2Array([at + Vector2(-100, -54), at + Vector2(100, -54), at + Vector2(76, -84),
		at + Vector2(-76, -84)]), UiStyle.CHILI)
	for x: float in [-48.0, 48.0]:
		_disc(at + Vector2(x, 48), 20, Color("cbd2d0"))


func _night_market(at: Vector2) -> void:
	_disc(at + Vector2(86, -52), 26, Color("fff0c2"))
	draw_circle(at + Vector2(98, -62), 20, Color("ead29d"), true, -1.0, true)
	for s: Array in [[-84.0, UiStyle.CHILI], [28.0, Color("2b74b8")]]:
		var o := at + Vector2(s[0], 0)
		_rect(Rect2(o + Vector2(-46, 6), Vector2(92, 46)), Color("f0d9a8"))
		_outline(PackedVector2Array([o + Vector2(-58, 6), o + Vector2(58, 6), o + Vector2(0, -44)]), s[1])
	draw_polyline(PackedVector2Array([at + Vector2(-130, -40), at + Vector2(-28, -58), at + Vector2(60, -30)]),
		UiStyle.INK, 3, true)
	for x: float in [-96.0, -60.0, -20.0, 20.0]:
		_disc(at + Vector2(x, -46), 7, UiStyle.MUSTARD)


func _lantern(at: Vector2, r: float, color: Color) -> void:
	_outline(_arc_points(at, r, r * 1.12, 0.0, TAU), color)
	for k: float in [-0.45, 0.0, 0.45]:
		draw_line(at + Vector2(r * k, -r), at + Vector2(r * k, r), color.lightened(0.3), 3, true)
	draw_rect(Rect2(at + Vector2(-r * 0.5, -r * 1.3), Vector2(r, r * 0.3)), UiStyle.INK)
	draw_rect(Rect2(at + Vector2(-r * 0.5, r), Vector2(r, r * 0.3)), UiStyle.INK)
	draw_line(at + Vector2(0, r * 1.3), at + Vector2(0, r * 1.9), UiStyle.MUSTARD, 5)


func _lanterns(at: Vector2) -> void:
	draw_polyline(_arc_points(at + Vector2(0, -62), 130, 24, 0.0, PI), UiStyle.INK, 3, true)
	_lantern(at + Vector2(-76, -18), 26, UiStyle.CHILI)
	_lantern(at + Vector2(0, -6), 32, UiStyle.MUSTARD)
	_lantern(at + Vector2(78, -18), 26, UiStyle.JADE)


func _rain(at: Vector2) -> void:
	for c: Array in [[Vector2(-42, -18), 32.0], [Vector2(0, -36), 42.0], [Vector2(44, -16), 30.0]]:
		_disc(at + c[0], c[1], Color("b9c9cf"))
	draw_style_box(UiStyle.box(Color("b9c9cf"), Color.TRANSPARENT, 0, 18), Rect2(at + Vector2(-66, -28), Vector2(132, 40)))
	for i in 6:
		var p := at + Vector2(-62 + i * 25, 24 + (i % 2) * 14)
		draw_line(p, p + Vector2(-9, 24), Color("2b74b8"), 7, true)


func _tube_houses(at: Vector2) -> void:
	var colours := [Color("e9b04a"), Color("7fb0a4"), Color("d9774a"), Color("f0d9a8")]
	var heights := [96.0, 120.0, 82.0, 104.0]
	for i in 4:
		var x := at.x - 108 + i * 54
		var top: float = at.y + 54 - heights[i]
		_rect(Rect2(x, top, 54, heights[i]), colours[i], 4)
		_outline(PackedVector2Array([Vector2(x - 6, top), Vector2(x + 60, top), Vector2(x + 48, top - 18),
			Vector2(x + 6, top - 18)]), Color("a8503a"))
		_rect(Rect2(x + 14, top + 16, 26, 30), Color("4f6f68"), 10)
		draw_line(Vector2(x + 6, top + 56), Vector2(x + 48, top + 56), UiStyle.INK, 5)


func _roof(at: Vector2, half: float, color: Color) -> void:
	_outline(PackedVector2Array([at + Vector2(-half - 18, -6), at + Vector2(-half + 4, 2), at + Vector2(half - 4, 2),
		at + Vector2(half + 18, -6), at + Vector2(half - 24, -28), at + Vector2(-half + 24, -28)]), color)


func _citadel(at: Vector2) -> void:
	_rect(Rect2(at + Vector2(-122, 6), Vector2(244, 48)), Color("b7684a"), 4)
	for i in 3:
		var x := -46.0 + i * 46.0
		draw_colored_polygon(_arc_points(at + Vector2(x, 36), 15, 20, PI, TAU), UiStyle.INK)
		draw_rect(Rect2(at + Vector2(x - 15, 35), Vector2(30, 18)), UiStyle.INK)
	_rect(Rect2(at + Vector2(-66, -30), Vector2(132, 36)), UiStyle.CHILI, 2)
	_roof(at + Vector2(0, 6), 92, Color("d99a1f"))
	_roof(at + Vector2(0, -30), 56, Color("d99a1f"))


func _beach(at: Vector2) -> void:
	# the Dragon Bridge behind, a basket boat in front
	draw_line(at + Vector2(-126, 2), at + Vector2(126, 2), UiStyle.INK, 8, true)
	var body := PackedVector2Array()
	for k in 41:
		var x := -110.0 + k * 5.0
		body.append(at + Vector2(x, -22 - absf(sin(x * 0.043)) * 38))
	draw_polyline(body, UiStyle.INK, 18, true)
	draw_polyline(body, UiStyle.MUSTARD, 11, true)
	_disc(at + Vector2(98, -54), 17, UiStyle.MUSTARD)
	draw_circle(at + Vector2(103, -58), 4, UiStyle.INK, true, -1.0, true)
	for row in 2:
		var wave := PackedVector2Array()
		for k in 49:
			wave.append(at + Vector2(-120 + k * 5.0, 26 + row * 24 + sin(k * 0.55 + row * 2) * 6))
		draw_polyline(wave, Color("2f8f9c"), 8, true)
	_outline(_arc_points(at + Vector2(-20, 20), 54, 34, 0.0, PI), Color("b07a45"))
	draw_line(at + Vector2(-20, 20), at + Vector2(24, -10), Color("8d5f47"), 7, true)


func _boat(at: Vector2) -> void:
	draw_rect(Rect2(at + Vector2(-124, 20), Vector2(248, 34)), Color("5f9ea8"))
	_outline(PackedVector2Array([at + Vector2(-100, -2), at + Vector2(-62, 34), at + Vector2(62, 34),
		at + Vector2(100, -8), at + Vector2(40, 8), at + Vector2(-42, 8)]), Color("8d5f47"))
	draw_line(at + Vector2(0, 8), at + Vector2(0, -72), UiStyle.INK, 6, true)
	_lantern(at + Vector2(30, -40), 19, UiStyle.CHILI)
	_lantern(at + Vector2(-32, -42), 19, UiStyle.MUSTARD)
	for x: float in [-92.0, 88.0]:
		_disc(at + Vector2(x, 42), 10, Color("ffc3c8"))
		draw_circle(at + Vector2(x, 38), 4, UiStyle.MUSTARD, true, -1.0, true)


## The ogre himself, between two torches under a full moon.
func _feast(at: Vector2) -> void:
	_disc(at + Vector2(122, -62), 24, Color("fff0c2"))
	for side: float in [-1.0, 1.0]:
		var foot := at + Vector2(side * 112.0, 58)
		_rect(Rect2(foot + Vector2(-7, -62), Vector2(14, 66)), Color("8d5f47"), 4)
		_outline(PackedVector2Array([foot + Vector2(0, -108), foot + Vector2(15, -76), foot + Vector2(10, -60),
			foot + Vector2(-10, -60), foot + Vector2(-15, -76)]), UiStyle.CHILI)
		draw_colored_polygon(PackedVector2Array([foot + Vector2(0, -88), foot + Vector2(7, -72),
			foot + Vector2(0, -63), foot + Vector2(-7, -72)]), UiStyle.MUSTARD)
	UiOgre.face(self, at + Vector2(0, 8), 56.0)


func _skyline(at: Vector2) -> void:
	for t: Array in [[-96.0, 98.0, 40.0], [88.0, 124.0, 34.0]]:
		var r := Rect2(at + Vector2(t[0] - t[2] / 2.0, 54 - t[1]), Vector2(t[2], t[1]))
		_rect(r, Color("5b4b78"), 12)
		for k in int(t[1] / 24.0) - 1:
			draw_line(r.position + Vector2(9, 20 + k * 22), r.position + Vector2(t[2] - 9, 20 + k * 22),
				Color("8ff0ff"), 5)
	# market clock gate
	_rect(Rect2(at + Vector2(-58, 4), Vector2(116, 50)), Color("f0d9a8"), 4)
	_rect(Rect2(at + Vector2(-24, -52), Vector2(48, 58)), Color("f0d9a8"), 4)
	_outline(PackedVector2Array([at + Vector2(-34, -52), at + Vector2(34, -52), at + Vector2(0, -78)]), Color("a8503a"))
	_disc(at + Vector2(0, -28), 15, UiStyle.PAPER)
	draw_line(at + Vector2(0, -28), at + Vector2(0, -38), UiStyle.INK, 3)
	draw_line(at + Vector2(0, -28), at + Vector2(8, -28), UiStyle.INK, 3)
	draw_colored_polygon(_arc_points(at + Vector2(0, 36), 20, 22, PI, TAU), UiStyle.INK)
	draw_rect(Rect2(at + Vector2(-20, 35), Vector2(40, 18)), UiStyle.INK)
