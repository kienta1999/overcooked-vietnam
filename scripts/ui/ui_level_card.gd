class_name UiLevelCard extends Button
## A shop sign on the street map: number, name, dishes, best stars and money.

const W := 336.0
const H := 420.0

var level_id: String
var number: int
var unlocked := false
## The last shop, at the dark end of the street.
var boss := false
var _dishes: Array = []
var _lift := 0.0


func _init(p_id: String, p_number: int) -> void:
	level_id = p_id
	number = p_number
	size = Vector2(W, H)
	pivot_offset = size / 2.0
	flat = true
	for state: String in ["normal", "hover", "pressed", "disabled", "hover_pressed", "focus"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	unlocked = SaveManager.is_unlocked(level_id)
	var level := LevelConfig.load_level(level_id)
	boss = not level.boss.is_empty()
	_dishes = UiData.family_dishes(level.weights.keys())


func _process(delta: float) -> void:
	var target := 1.0 if has_focus() else 0.0
	var next := move_toward(_lift, target, delta * 8.0)
	if next != _lift:
		_lift = next
		scale = Vector2.ONE * (1.0 + _lift * 0.07)
		z_index = 1 if _lift > 0.0 else 0
	queue_redraw()


func _draw() -> void:
	var on := has_focus()
	var paper := UiStyle.PAPER if unlocked else Color("ded0b0")
	if boss:
		paper = Color("33264a")
	var frame := UiStyle.box(paper, UiStyle.CHILI if on else UiStyle.INK, 10 if on else 5, 34, 18 if on else 10)
	draw_style_box(frame, Rect2(Vector2.ZERO, size))
	var head := Rect2(18, 18, W - 36, 116)
	var band: Color = [UiStyle.CHILI, UiStyle.JADE, Color("7b4a9e"), Color("2b74b8"), Color("b5622f")][(number - 1) % 5]
	if boss:
		draw_style_box(UiStyle.box(Color("150d22"), UiStyle.INK, 4, 22), head)
		UiOgre.eyes(self, Vector2(W / 2.0, 72), 190)
		UiStyle.text(self, Vector2(W / 2.0, 111), tr(UiData.level_key(level_id)), 38, UiStyle.MUSTARD,
			UiStyle.title_font(), HORIZONTAL_ALIGNMENT_CENTER, 0, UiStyle.INK, head.size.x - 24)
		# the dishes keep a light ground: they are dark themselves
		draw_style_box(UiStyle.box(Color("f1e0b6"), UiStyle.INK, 4, 22), Rect2(34, 144, W - 68, 158))
	else:
		draw_style_box(UiStyle.box(band if unlocked else UiStyle.MUTED, UiStyle.INK, 4, 22), head)
		_title(tr(UiData.level_key(level_id)), head)
	draw_circle(Vector2(W / 2.0, 0), 34, UiStyle.MUSTARD, true, -1.0, true)
	draw_arc(Vector2(W / 2.0, 0), 34, 0, TAU, 40, UiStyle.INK, 5, true)
	UiStyle.text(self, Vector2(W / 2.0, 0), str(number), 40, UiStyle.INK, UiStyle.title_font())
	var per_row := 2 if _dishes.size() == 4 else 3
	for i in _dishes.size():
		var row := i / per_row
		var in_row := mini(_dishes.size() - row * per_row, per_row)
		var rows := (_dishes.size() + per_row - 1) / per_row
		var s := 76.0 if rows > 1 else (104.0 if in_row < 3 else 90.0)
		var center := Vector2(W / 2.0 + ((i % per_row) - (in_row - 1) / 2.0) * (s + 8),
			(223.0 if boss else 220.0 if rows > 1 else 212.0) + (row - (rows - 1) / 2.0) * (s - 4))
		UiData.draw_dish(self, center, s, _dishes[i])
	for i in 3:
		UiStyle.star(self, Vector2(W / 2.0 + (i - 1) * 68, 334 - (8 if i == 1 else 0)), 30,
			i < SaveManager.best_stars(level_id))
	var best := SaveManager.best_money(level_id)
	var line := tr("SELECT_BEST") % UiData.money(best) if best > 0 else tr("SELECT_NEW")
	if unlocked:
		UiStyle.text(self, Vector2(W / 2.0, 388), line, 28, UiStyle.CREAM if boss else UiStyle.MUTED, null, HORIZONTAL_ALIGNMENT_CENTER, 0,
		UiStyle.INK, W - 40)
	if not unlocked:
		draw_style_box(UiStyle.box(Color(0.23, 0.12, 0.1, 0.8), Color.TRANSPARENT, 0, 28), Rect2(18, 142, W - 36, 260))
		var c := Vector2(W / 2.0, 250)
		draw_arc(c + Vector2(0, -20), 34, PI, TAU, 24, UiStyle.CREAM, 13, true)
		draw_style_box(UiStyle.box(UiStyle.MUSTARD, UiStyle.INK, 4, 12), Rect2(c + Vector2(-52, -20), Vector2(104, 80)))
		draw_circle(c + Vector2(0, 14), 11, UiStyle.INK, true, -1.0, true)
		UiStyle.text(self, Vector2(W / 2.0, 350), tr("SELECT_LOCKED"), 25, UiStyle.CREAM, null,
			HORIZONTAL_ALIGNMENT_CENTER, 0, UiStyle.INK, W - 56)


## Name on one line, or split over two when it is long.
func _title(value: String, head: Rect2) -> void:
	var words := value.split(" ")
	var font := UiStyle.title_font()
	if font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, 44).x <= head.size.x - 24:
		UiStyle.text(self, head.get_center(), value, 44, Color.WHITE, font)
		return
	if words.size() == 1:  # Japanese, Chinese and Thai names have no spaces: one smaller line
		UiStyle.text(self, head.get_center(), value, 44, Color.WHITE, font,
			HORIZONTAL_ALIGNMENT_CENTER, 0, UiStyle.INK, head.size.x - 24)
		return
	var cut := (words.size() + 1) / 2
	var lines: Array[String] = [" ".join(words.slice(0, cut)), " ".join(words.slice(cut))]
	for i in 2:
		UiStyle.text(self, head.get_center() + Vector2(0, -16 + i * 44), lines[i], 38, Color.WHITE, font,
			HORIZONTAL_ALIGNMENT_CENTER, 0, UiStyle.INK, head.size.x - 24)
