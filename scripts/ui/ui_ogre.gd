class_name UiOgre extends RefCounted
## Chằn Tinh as the menus draw him: the boss bar, his card, the street and the strip.
## Never sets a transform, so it can be drawn inside a screen that has its own.

const SKIN := Color("8b9446")
const SKIN_DARK := Color("6c7234")
const ANGRY_SKIN := Color("b7683a")
## In the last course the ogre itself is red.
const HOT_SKIN := Color("d0552f")
const HAIR := Color("221610")
const GOLD := Color("f2bd2f")


## `full` goes from 0 (starving: mouth open, drooling) to 1 (stuffed: eyes shut, smiling).
## `r` is the half height of the head; the topknot reaches 1.4 r above `at`.
static func face(ci: CanvasItem, at: Vector2, r: float, full: float = 0.0, angry: bool = false,
		course: int = 0) -> void:
	var skin := ANGRY_SKIN if angry else SKIN.lerp(HOT_SKIN, clampf(course / 2.0, 0.0, 1.0))
	var shade := skin.darkened(0.22)
	var line := maxf(2.0, r * 0.07)
	for side: float in [-1.0, 1.0]:
		var ear := at + Vector2(side * r * 1.02, -r * 0.02)
		_shape(ci, _oval(ear, r * 0.24, r * 0.3), skin, line)
		ci.draw_arc(ear + Vector2(side * r * 0.08, r * 0.36), r * 0.19, 0, TAU, 24, HAIR, line * 2.2, true)
		ci.draw_arc(ear + Vector2(side * r * 0.08, r * 0.36), r * 0.19, 0, TAU, 24, GOLD, line * 1.3, true)
	# topknot with its red tie
	_shape(ci, _oval(at + Vector2(0, -r * 1.13), r * 0.3, r * 0.27), HAIR, line)
	# the jaw is wider than the brow
	var head := PackedVector2Array()
	for k in 40:
		var a := TAU * k / 40.0
		var wide := 1.0 + 0.08 * maxf(sin(a), 0.0) + 0.07 * full * maxf(sin(a), 0.0)
		head.append(at + Vector2(cos(a) * r * wide, sin(a) * r * 0.98))
	_shape(ci, head, skin, line)
	_shape(ci, PackedVector2Array([at + Vector2(-r * 0.34, -r * 0.9), at + Vector2(-r * 0.18, -r * 1.04),
		at + Vector2(r * 0.18, -r * 1.04), at + Vector2(r * 0.34, -r * 0.9), at + Vector2(0, -r * 0.8)]), HAIR, line)
	ci.draw_line(at + Vector2(-r * 0.22, -r * 1.02), at + Vector2(r * 0.22, -r * 1.02), UiStyle.CHILI, r * 0.13, true)
	var stuffed := full >= 0.999 and not angry
	for side: float in [-1.0, 1.0]:
		var eye := at + Vector2(side * r * 0.4, -r * 0.22)
		if stuffed:
			ci.draw_arc(eye + Vector2(0, r * 0.08), r * 0.18, PI * 1.12, PI * 1.88, 16, HAIR, line * 1.4, true)
		else:
			_shape(ci, _oval(eye, r * 0.21, r * 0.19), Color("fffaea"), line)
			ci.draw_circle(eye + Vector2(-side * r * 0.04, r * 0.02), r * 0.11, HAIR, true, -1.0, true)
			ci.draw_circle(eye + Vector2(-side * r * 0.08, -r * 0.03), r * 0.04, Color.WHITE, true, -1.0, true)
		# bushy brows: pulled down in the middle when angry, a little when hungry, level when full
		var tilt := r * (0.2 if angry else lerpf(0.04, -0.06, full))
		var outer := at + Vector2(side * r * 0.74, -r * 0.5 - tilt * 0.4)
		var inner := at + Vector2(side * r * 0.1, -r * 0.5 + tilt)
		_shape(ci, PackedVector2Array([outer + Vector2(side * r * 0.1, -r * 0.02), outer + Vector2(-side * r * 0.04, -r * 0.2),
			outer.lerp(inner, 0.35) + Vector2(0, -r * 0.17), outer.lerp(inner, 0.6) + Vector2(0, -r * 0.24),
			inner + Vector2(-side * r * 0.04, -r * 0.14), inner + Vector2(-side * r * 0.02, r * 0.04),
			outer.lerp(inner, 0.5) + Vector2(0, r * 0.02)]), HAIR, line)
		if full > 0.45 and not angry:
			ci.draw_colored_polygon(_oval(at + Vector2(side * r * 0.68, r * 0.14), r * 0.17, r * 0.11),
				Color(0.85, 0.35, 0.25, 0.5 * full))
	# mouth: a gaping one for a starving ogre, a grin once it has eaten
	var open := r * (0.34 if angry else lerpf(0.34, 0.05, full))
	var top := at.y + r * 0.42
	var half := r * 0.62
	var lips := PackedVector2Array()
	for k in 17:
		var x := -half + half * 2.0 * k / 16.0
		var bow := 1.0 - pow(x / half, 2.0)
		lips.append(Vector2(at.x + x, top + bow * r * 0.07 * full))
	for k in 17:
		var x := half - half * 2.0 * k / 16.0
		var bow := 1.0 - pow(x / half, 2.0)
		lips.append(Vector2(at.x + x, top + r * 0.07 * full + bow * (open + r * 0.05) + r * 0.02))
	_shape(ci, lips, Color("5a1f1a"), line)
	if open > r * 0.16:
		ci.draw_colored_polygon(_oval(Vector2(at.x, top + open * 0.8), r * 0.26, open * 0.24), Color("d9605a"))
	for side: float in [-1.0, 1.0]:
		var foot := Vector2(at.x + side * r * 0.34, top + open * 0.72 + r * 0.1)
		_shape(ci, PackedVector2Array([foot + Vector2(-r * 0.11, 0), foot + Vector2(side * r * 0.02, -r * 0.36),
			foot + Vector2(r * 0.11, 0), foot + Vector2(0, r * 0.05)]), Color("fff3d6"), line * 0.8)
	if full < 0.35 and not angry:
		var drop := Vector2(at.x + r * 0.54, top + open * 0.55 + r * 0.2)
		_shape(ci, PackedVector2Array([drop + Vector2(0, -r * 0.2), drop + Vector2(r * 0.08, 0),
			drop + Vector2(r * 0.05, r * 0.08), drop + Vector2(-r * 0.05, r * 0.08), drop + Vector2(-r * 0.08, 0)]),
			Color("bfe6f5"), line * 0.6)
	# the big nose sits over everything
	var nose := at + Vector2(0, r * 0.13)
	_shape(ci, _oval(nose, r * 0.31, r * 0.23), shade, line)
	for side: float in [-1.0, 1.0]:
		ci.draw_circle(nose + Vector2(side * r * 0.13, r * 0.08), r * 0.06, HAIR, true, -1.0, true)


## Only what looks out of the dark: two eyes and the brows. `width` spans both brows.
static func eyes(ci: CanvasItem, at: Vector2, width: float) -> void:
	var u := width / 2.0
	for side: float in [-1.0, 1.0]:
		var eye := at + Vector2(side * u * 0.5, 0)
		ci.draw_colored_polygon(_oval(eye, u * 0.33, u * 0.25), Color(1.0, 0.8, 0.3, 0.25))
		_shape(ci, _oval(eye, u * 0.26, u * 0.19), Color("ffd75e"), 3.0)
		ci.draw_circle(eye + Vector2(-side * u * 0.05, u * 0.02), u * 0.11, HAIR, true, -1.0, true)
		ci.draw_circle(eye + Vector2(-side * u * 0.09, -u * 0.04), u * 0.04, Color.WHITE, true, -1.0, true)
		var brow := PackedVector2Array([at + Vector2(side * u, -u * 0.34), at + Vector2(side * u * 0.84, -u * 0.48),
			at + Vector2(side * u * 0.5, -u * 0.43), at + Vector2(side * u * 0.12, -u * 0.22),
			at + Vector2(side * u * 0.14, -u * 0.07), at + Vector2(side * u * 0.52, -u * 0.24),
			at + Vector2(side * u * 0.86, -u * 0.27)])
		ci.draw_colored_polygon(brow, HAIR)
		brow.append(brow[0])
		ci.draw_polyline(brow, SKIN, 3.0, true)


static func _oval(at: Vector2, rx: float, ry: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for k in 28:
		var a := TAU * k / 28.0
		out.append(at + Vector2(cos(a) * rx, sin(a) * ry))
	return out


static func _shape(ci: CanvasItem, points: PackedVector2Array, fill: Color, width: float) -> void:
	ci.draw_colored_polygon(points, fill)
	var loop := points.duplicate()
	loop.append(points[0])
	ci.draw_polyline(loop, UiStyle.INK, width, true)
