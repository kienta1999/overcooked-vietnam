class_name UiTicket extends Control
## One order: that exact version of the dish, its tier, its parts and a draining timer. Slides in, shakes when urgent, leaves happy or angry.

const W := 232.0
const H := 196.0
## Five ingredients need a little more room to stay readable.
const W_LONG := 256.0
const URGENT := 0.25

var uid: int
var recipe_id: String
var ratio := 1.0
var target_x := 0.0
var leaving := 0.0  # > 0 once served or expired
var happy := false
## The oldest order wears a flag: serving it keeps the tip multiplier growing.
var first := false
## 0..1, how far the flag has unrolled.
var mark := 0.0
var _time := 0.0


func _init(p_uid: int, p_recipe: String, x: float) -> void:
	uid = p_uid
	recipe_id = p_recipe
	target_x = x
	size = Vector2(width_for(p_recipe), H)
	pivot_offset = Vector2(size.x / 2.0, 0)
	position = Vector2(x - 420.0, 0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


static func width_for(p_recipe: String) -> float:
	return W_LONG if UiData.ticket_parts(p_recipe).size() >= 5 else W


func leave(p_happy: bool) -> void:
	if leaving <= 0.0:
		happy = p_happy
		leaving = 0.001


func _process(delta: float) -> void:
	_time += delta
	if leaving <= 0.0:
		mark = move_toward(mark, 1.0 if first else 0.0, delta * 3.5)
	if leaving > 0.0:
		leaving += delta
		position.y += (-260.0 if happy else 420.0) * leaving * delta
		rotation = 0.0 if happy else leaving * 0.45
		modulate.a = clampf(1.6 - leaving * 2.2, 0.0, 1.0)
		if happy:
			scale = Vector2.ONE * (1.0 + sin(minf(leaving * 5.0, PI)) * 0.14)
		if leaving > 0.75:
			queue_free()
	else:
		position.x = lerpf(position.x, target_x, 1.0 - exp(-12.0 * delta))
		var urgent := ratio < URGENT
		rotation = sin(_time * 38.0) * 0.022 if urgent else 0.0
		position.y = absf(sin(_time * 19.0)) * -5.0 if urgent else 0.0
	queue_redraw()


func bar_color() -> Color:
	if ratio > 0.5:
		return Color("e8b923").lerp(Color("2f9e57"), (ratio - 0.5) * 2.0)
	return Color("d5362a").lerp(Color("e8b923"), ratio * 2.0)


func _draw() -> void:
	var urgent := ratio < URGENT and leaving <= 0.0
	var fill := UiStyle.PAPER
	var edge := UiStyle.INK
	if leaving > 0.0:
		fill = Color("cdeeb5") if happy else Color("f6b7a8")
		edge = UiStyle.JADE_DARK if happy else UiStyle.CHILI_DARK
	elif urgent and fmod(_time, 0.5) < 0.25:
		fill = Color("ffe0d2")
		edge = UiStyle.CHILI
	draw_style_box(UiStyle.box(fill, edge, 5, 24, 8), Rect2(Vector2.ZERO, size))
	var w := size.x
	UiData.draw_dish(self, Vector2(w / 2.0, 62), 104, recipe_id)
	# tier marks: one, two or three pips, so versions of one dish differ at a glance
	for i in UiData.tier(recipe_id):
		var pip := Vector2(24, 26 + i * 26)
		draw_colored_polygon(PackedVector2Array([pip + Vector2(0, -12), pip + Vector2(12, 0), pip + Vector2(0, 12),
			pip + Vector2(-12, 0)]), UiStyle.CHILI)
		draw_polyline(PackedVector2Array([pip + Vector2(0, -12), pip + Vector2(12, 0), pip + Vector2(0, 12),
			pip + Vector2(-12, 0), pip + Vector2(0, -12)]), UiStyle.INK, 3, true)
	var parts := UiData.ticket_parts(recipe_id)
	draw_style_box(UiStyle.box(Color("f1e0b6"), Color.TRANSPARENT, 0, 16), Rect2(8, 116, w - 16, 48))
	var step := minf(48.0, (w - 16.0) / maxi(parts.size(), 1))
	for i in parts.size():
		UiData.draw_part(self, Vector2(w / 2.0 + (i - (parts.size() - 1) / 2.0) * step, 140), step - 1.0, parts[i])
	var bar := Rect2(14, 171, w - 28, 15)
	draw_style_box(UiStyle.box(Color("d8c8a6"), Color.TRANSPARENT, 0, 8), bar)
	if ratio > 0.02:
		draw_style_box(UiStyle.box(bar_color(), Color.TRANSPARENT, 0, 8), Rect2(bar.position,
			Vector2(bar.size.x * clampf(ratio, 0.0, 1.0), bar.size.y)))
	if mark > 0.0:
		_draw_flag()
	if leaving > 0.0:
		var c := Vector2(w / 2.0, 66)
		draw_circle(c, 46, UiStyle.JADE if happy else UiStyle.CHILI, true, -1.0, true)
		draw_arc(c, 46, 0, TAU, 40, UiStyle.CREAM, 5, true)
		if happy:
			draw_polyline(PackedVector2Array([c + Vector2(-22, 0), c + Vector2(-6, 17), c + Vector2(24, -15)]),
				Color.WHITE, 11, true)
		else:
			draw_line(c + Vector2(-17, -17), c + Vector2(17, 17), Color.WHITE, 11, true)
			draw_line(c + Vector2(-17, 17), c + Vector2(17, -17), Color.WHITE, 11, true)


## A mustard ribbon with a star hanging over the top right corner: "this one next".
func _draw_flag() -> void:
	var drop := ease(mark, -2.0)
	var grow := 1.0 + sin(mark * PI) * 0.3
	var bob := sin(_time * 3.0) * 1.5 if mark >= 1.0 else 0.0
	draw_set_transform(Vector2(size.x - 34.0, -22.0 + bob), 0.0, Vector2(grow, drop * grow))
	var ribbon := PackedVector2Array([Vector2(-23, 0), Vector2(23, 0), Vector2(23, 66), Vector2(0, 52),
		Vector2(-23, 66)])
	var shade := PackedVector2Array()
	for point: Vector2 in ribbon:
		shade.append(point + Vector2(3, 5))
	draw_colored_polygon(shade, Color(0.15, 0.05, 0.02, 0.25))
	draw_colored_polygon(ribbon, UiStyle.MUSTARD)
	ribbon.append(ribbon[0])
	draw_polyline(ribbon, UiStyle.INK, 4.0, true)
	var star := PackedVector2Array()
	for i in 10:
		star.append(Vector2(0, 27) + Vector2.from_angle(-PI / 2.0 + i * PI / 5.0) * (17.0 if i % 2 == 0 else 8.0))
	draw_colored_polygon(star, UiStyle.CREAM)
	star.append(star[0])
	draw_polyline(star, UiStyle.INK, 3.0, true)
	draw_set_transform(Vector2.ZERO)
