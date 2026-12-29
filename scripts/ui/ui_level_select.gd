class_name UiLevelSelect extends UiScreen
## A winding street of shops that scrolls sideways: the neighbourhood first, then the
## journey from north to south with a signpost at the start of each region.

const CARD_X0 := 300.0
const CARD_STEP := 396.0
const SIGN_GAP := 250.0  # extra room before a card that opens a region
const CARD_Y_LOW := 370.0
const CARD_Y_HIGH := 240.0
const WORLD_PAD := 200.0
const ROAD_DROP := 40.0
## A card is on screen when it is at least this far inside the stage.
const EDGE := 12.0
const HOOD_LEVELS := 5
## Width between the arrows that the strip of dots may take.
const STRIP_ROOM := 1010.0
## level id that opens a region -> name of the region
const REGIONS := {"ha_noi": "REGION_NORTH", "hue": "REGION_CENTRAL", "sai_gon": "REGION_SOUTH"}

var cards: Array[UiLevelCard] = []
var street: Control
var back_button: Button
var prev_button: Button
var next_button: Button
## Distance the street has moved left, in stage pixels.
var scroll := 0.0
## Where the plate of the dots was drawn last.
var strip_plate := Rect2()

var _strip: UiCanvas
var _last_card: UiLevelCard
var _centre := true  # false while the mouse picks cards, so the street holds still
var _snap := true
var _wheel_at := 0
## Signposts: {"x": centre, "boards": [[text key, colour], ...]}
var _signs: Array[Dictionary] = []
var _world_w := 1920.0


func build() -> void:
	var ground := ColorRect.new()
	ground.color = Color("f3e0b5")
	ground.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(ground)
	street = Control.new()
	street.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(street)
	var ids := LevelConfig.all_ids()
	var spots: Array[Vector2] = []
	var x := CARD_X0
	_signs = [{"x": CARD_X0 / 2.0 + 6.0, "boards": [["SELECT_HOOD", UiStyle.JADE]]}]
	for i in ids.size():
		var boards: Array = []
		if i == HOOD_LEVELS:
			boards.append(["SELECT_JOURNEY", UiStyle.CHILI])
		if REGIONS.has(ids[i]):
			boards.append([REGIONS[ids[i]], _region_colour(ids[i])])
		if UiData.is_boss(ids[i]):
			boards.append(["SELECT_FINALE", Color("5b2f63")])
		if not boards.is_empty():
			# centre of the space between the two cards
			_signs.append({"x": x - (CARD_STEP - UiLevelCard.W) / 2.0 + SIGN_GAP / 2.0, "boards": boards})
			x += SIGN_GAP
		spots.append(Vector2(x, CARD_Y_LOW if i % 2 == 0 else CARD_Y_HIGH))
		x += CARD_STEP
	_world_w = maxf(1920.0, spots[-1].x + UiLevelCard.W + WORLD_PAD)
	var scenery := UiStreet.new(ids, spots, _signs, _world_w)
	street.add_child(scenery)
	for i in ids.size():
		var card := UiLevelCard.new(ids[i], i + 1)
		card.position = spots[i]
		card.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
		card.pressed.connect(_pick.bind(card))
		card.focus_entered.connect(_on_card_focused.bind(card))
		card.focus_mode = Control.FOCUS_ALL
		cards.append(card)
		# not add_item(): mouse_entered must not move the street under a resting pointer
		items.append(card)
		street.add_child(card)

	stage.add_child(UiCanvas.new(_paint_title, Rect2(0, 0, 1920, 180)))
	_strip = UiCanvas.new(_paint_strip, Rect2(0, 826, 1920, 80))
	stage.add_child(_strip)
	prev_button = _arrow(Rect2(366, 828, 72, 72), -1)
	next_button = _arrow(Rect2(1482, 828, 72, 72), 1)
	back_button = button("MENU_BACK", Rect2(100, 920, 300, 80), Game.goto_lobby)
	var bar := UiHintBar.new([["move", "HINT_MOVE"], ["accept", "HINT_SELECT"], ["back", "HINT_BACK"]])
	bar.position = Vector2(0, 928)
	stage.add_child(bar)


static func _region_colour(level_id: String) -> Color:
	match level_id:
		"ha_noi": return Color("2b74b8")
		"hue": return Color("7b4a9e")
		_: return Color("b5622f")


## The newest open level.
func first_item() -> Control:
	var best: Control = cards[0]
	for card: UiLevelCard in cards:
		if card.unlocked and SaveManager.best_stars(card.level_id) == 0:
			return card
		if card.unlocked:
			best = card
	return best


func max_scroll() -> float:
	return _world_w - 1920.0


## Whether the whole card is inside the stage right now.
func is_card_visible(card: UiLevelCard) -> bool:
	var left := card.position.x - scroll
	return left >= 0.0 and left + UiLevelCard.W <= 1920.0


func _process(delta: float) -> void:
	var card := focused() as UiLevelCard
	var before := scroll
	if card != null:
		var target := clampf(card.position.x + UiLevelCard.W / 2.0 - 960.0, 0.0, max_scroll())
		if _snap:
			_snap = false
			scroll = target
		elif _centre:
			scroll = lerpf(scroll, target, 1.0 - exp(-10.0 * delta))
			if absf(scroll - target) < 0.5:
				scroll = target
		# never let the focused card leave the screen, however far it jumped
		scroll = clampf(scroll, card.position.x + UiLevelCard.W + EDGE - 1920.0, card.position.x - EDGE)
		scroll = clampf(scroll, 0.0, max_scroll())
	street.position.x = -roundf(scroll)
	prev_button.visible = scroll > 1.0
	next_button.visible = scroll < max_scroll() - 1.0
	var nudge := absf(sin(Time.get_ticks_msec() * 0.004)) * 6.0
	prev_button.position.x = 369.0 - nudge
	next_button.position.x = 1479.0 + nudge
	if scroll != before or card != _last_card:
		_strip.queue_redraw()
	if card != null:
		_last_card = card


func _on_card_focused(card: UiLevelCard) -> void:
	_focused = card
	_strip.queue_redraw()


## Moves along the street in level order. Keys and pads wrap round, the wheel stops at the ends.
func step(direction: int, wrap: bool = true) -> void:
	var i := cards.find(focused() as UiLevelCard)
	if i < 0:
		i = maxi(cards.find(_last_card), 0)
	var j := posmod(i + direction, cards.size()) if wrap else clampi(i + direction, 0, cards.size() - 1)
	_centre = true
	focus_item(cards[j])


func _arrow(rect: Rect2, direction: int) -> Button:
	var b := Button.new()
	b.position = rect.position
	b.size = rect.size
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(step.bind(direction, false))
	b.draw.connect(func() -> void:
		var c := b.size / 2.0
		b.draw_polyline(PackedVector2Array([c + Vector2(-8 * direction, -18), c + Vector2(11 * direction, 0),
			c + Vector2(-8 * direction, 18)]), UiStyle.CHILI, 11.0, true))
	for state: String in ["normal", "hover", "pressed"]:
		var style := UiStyle.box(UiStyle.MUSTARD if state == "pressed" else UiStyle.PAPER, UiStyle.INK, 5, 30, 8)
		b.add_theme_stylebox_override(state, style)
	stage.add_child(b)
	return b


func _card_at(at: Vector2) -> UiLevelCard:
	for card: UiLevelCard in cards:
		if card.get_global_rect().has_point(at):
			return card
	return null


func _input(event: InputEvent) -> void:
	if not Game.busy and is_visible_in_tree():
		var motion := event as InputEventMouseMotion
		if motion != null:
			UiInput.last_device = -1
			var card := _card_at(motion.position)
			var on_arrow := (prev_button.visible and prev_button.get_global_rect().has_point(motion.position)) \
				or (next_button.visible and next_button.get_global_rect().has_point(motion.position))
			if card != null and not on_arrow and card != focused() and is_card_visible(card):
				_centre = false
				focus_item(card)
			return
		var click := event as InputEventMouseButton
		if click != null and click.pressed:
			var direction := 0
			if click.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_LEFT]:
				direction = -1
			elif click.button_index in [MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_RIGHT]:
				direction = 1
			if direction != 0:
				get_viewport().set_input_as_handled()
				# trackpads send a burst of wheel events
				if Time.get_ticks_msec() - _wheel_at >= 90:
					_wheel_at = Time.get_ticks_msec()
					step(direction, false)
				return
	super._input(event)


func _pick(card: UiLevelCard) -> void:
	if not is_card_visible(card):
		# a click on a card that is cut off only brings it into view
		_centre = true
		focus_item(card)
		return
	if card.unlocked:
		AudioManager.play(&"ui_ok")
		Game.start_level(card.level_id)
	else:
		AudioManager.play(&"deny")


func back() -> void:
	AudioManager.play(&"ui_back")
	Game.goto_lobby()


func handle(act: StringName, device: int) -> void:
	var on_card := focused() is UiLevelCard
	match act:
		&"left", &"right":
			if on_card:
				step(1 if act == &"right" else -1)
			else:
				_return_to_street()
		&"down":
			if on_card:
				focus_item(back_button)
		&"up":
			if not on_card:
				_return_to_street()
		_:
			super.handle(act, device)


func _return_to_street() -> void:
	_centre = true
	focus_item(_last_card if _last_card != null else first_item())


func _paint_title(c: UiCanvas) -> void:
	UiStyle.plate(c, Rect2(610, 34, 700, 120), UiStyle.CHILI, UiStyle.CREAM, 60)
	UiStyle.text(c, Vector2(960, 94), tr("SELECT_TITLE"), 66, UiStyle.CREAM, UiStyle.title_font(),
		HORIZONTAL_ALIGNMENT_CENTER, 0, UiStyle.INK, 600)


## A dot per shop in two named halves, the boss a little apart at the end: where you are on the
## street and how much more there is.
func _paint_strip(c: UiCanvas) -> void:
	var half_gap := 70.0
	var boss_gap := 16.0
	var count := cards.size()
	var labels := [tr("SELECT_HOOD"), tr("SELECT_JOURNEY")]
	var font := UiStyle.heavy_font()
	var lw: float = maxf(font.get_string_size(labels[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x,
		font.get_string_size(labels[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x)
	var bosses := cards.filter(func(card: UiLevelCard) -> bool: return card.boss).size()
	var extra := half_gap + boss_gap * bosses
	# the plate has to stay between the two arrows
	var step_x := minf(46.0, (STRIP_ROOM - (lw + 60.0) * 2.0 - extra) / (count - 1))
	var width := step_x * (count - 1) + extra
	var x0 := 960.0 - width / 2.0
	strip_plate = Rect2(x0 - lw - 60, 6, width + (lw + 60) * 2.0, 64)
	c.draw_style_box(UiStyle.box(UiStyle.CREAM, UiStyle.INK, 4, 32, 6), strip_plate)
	UiStyle.text(c, Vector2(x0 - 34, 38), labels[0], 26, UiStyle.JADE_DARK, font, HORIZONTAL_ALIGNMENT_RIGHT)
	UiStyle.text(c, Vector2(x0 + width + 34, 38), labels[1], 26, UiStyle.CHILI_DARK, font,
		HORIZONTAL_ALIGNMENT_LEFT)
	c.draw_line(Vector2(x0 + step_x * (HOOD_LEVELS - 1) + (step_x + half_gap) / 2.0, 20),
		Vector2(x0 + step_x * (HOOD_LEVELS - 1) + (step_x + half_gap) / 2.0, 56), Color("cbb98f"), 4)
	for i in count:
		var card := cards[i]
		var at := Vector2(x0 + i * step_x + (half_gap if i >= HOOD_LEVELS else 0.0) + (boss_gap if card.boss else 0.0), 38)
		var here := card == focused()
		var seen := is_card_visible(card)
		var fill := UiStyle.MUSTARD if SaveManager.best_stars(card.level_id) > 0 else \
			(UiStyle.PAPER if card.unlocked else Color("cdbd9c"))
		if card.boss and SaveManager.best_stars(card.level_id) == 0:
			fill = Color("33264a")
		var r := 19.0 if here else (16.0 if card.boss else 13.0)
		c.draw_circle(at, r, UiStyle.CHILI if here else fill, true, -1.0, true)
		c.draw_arc(at, r, 0, TAU, 32, UiStyle.INK if seen else UiStyle.MUTED, 4.0 if seen else 2.0, true)
		if here:
			UiStyle.text(c, at, str(card.number), 24, UiStyle.CREAM, UiStyle.title_font())
		elif card.boss:
			for side: float in [-1.0, 1.0]:
				c.draw_circle(at + Vector2(side * 6.0, 1), 4.0, Color("ffd75e"), true, -1.0, true)
				c.draw_line(at + Vector2(side * 11.0, -8), at + Vector2(side * 2.0, -4), UiStyle.INK, 3.0, true)
