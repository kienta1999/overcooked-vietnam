class_name UiLevelSelect extends UiScreen
## Five shops along a winding street.

const SPOTS: Array[Vector2] = [Vector2(70, 430), Vector2(431, 255), Vector2(792, 430), Vector2(1153, 255),
	Vector2(1514, 430)]

var cards: Array[UiLevelCard] = []


func build() -> void:
	add_child(UiCanvas.new(_paint_map))
	var map := get_child(get_child_count() - 1) as Control
	map.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	map.mouse_filter = Control.MOUSE_FILTER_STOP
	stage.add_child(UiCanvas.new(_paint_street, Rect2(Vector2.ZERO, STAGE)))
	var ids := LevelConfig.all_ids()
	for i in ids.size():
		var card := UiLevelCard.new(ids[i], i + 1)
		card.position = SPOTS[i % SPOTS.size()]
		card.pressed.connect(_pick.bind(card))
		cards.append(card)
		add_item(card)
	button("MENU_BACK", Rect2(100, 920, 300, 80), Game.goto_lobby)
	var bar := UiHintBar.new([["move", "HINT_MOVE"], ["accept", "HINT_SELECT"], ["back", "HINT_BACK"]])
	bar.position = Vector2(0, 928)
	stage.add_child(bar)


## The newest open level.
func first_item() -> Control:
	var best: Control = cards[0]
	for card: UiLevelCard in cards:
		if card.unlocked and SaveManager.best_stars(card.level_id) == 0:
			return card
		if card.unlocked:
			best = card
	return best


func _paint_map(c: UiCanvas) -> void:
	var s := c.size
	c.draw_rect(Rect2(Vector2.ZERO, s), Color("f3e0b5"))
	# city blocks between lanes
	var row := 0
	var y := -40.0
	while y < s.y:
		var x := -60.0 - (row % 2) * 90.0
		var i := 0
		while x < s.x:
			var w := 150.0 + float((i * 53 + row * 31) % 110)
			var green := (i * 7 + row * 3) % 9 == 0
			c.draw_style_box(UiStyle.box(Color("bcd39a") if green else Color("ead29d"), Color("dcbc80"), 3, 18),
				Rect2(x, y, w, 132))
			x += w + 26.0
			i += 1
		y += 158.0
		row += 1
	# the river
	var river := PackedVector2Array()
	for i in 41:
		var x := s.x * i / 40.0
		river.append(Vector2(x, s.y - 215 + sin(i * 0.34) * 42))
	c.draw_polyline(river, Color("7fb8b2"), 110, true)
	c.draw_polyline(river, Color("9acfc8"), 70, true)


func _paint_street(c: UiCanvas) -> void:
	var path := PackedVector2Array()
	var anchors: Array[Vector2] = [Vector2(-300, 700)]
	for spot: Vector2 in SPOTS:
		anchors.append(spot + Vector2(UiLevelCard.W / 2.0, UiLevelCard.H / 2.0 + 40))
	anchors.append(Vector2(2220, 500))
	for i in anchors.size() - 1:
		for k in 16:
			var f := k / 16.0
			path.append(Vector2(lerpf(anchors[i].x, anchors[i + 1].x, f),
				lerpf(anchors[i].y, anchors[i + 1].y, smoothstep(0.0, 1.0, f))))
	c.draw_polyline(path, Color("8d6a55"), 84, true)
	c.draw_polyline(path, Color("b9957a"), 66, true)
	for i in range(0, path.size() - 2, 4):
		c.draw_line(path[i], path[i + 2], UiStyle.CREAM, 7, true)
	UiStyle.plate(c, Rect2(610, 34, 700, 120), UiStyle.CHILI, UiStyle.CREAM, 60)
	UiStyle.text(c, Vector2(960, 94), tr("SELECT_TITLE"), 66, UiStyle.CREAM, UiStyle.title_font(),
		HORIZONTAL_ALIGNMENT_CENTER, 0, UiStyle.INK, 600)


func _pick(card: UiLevelCard) -> void:
	if card.unlocked:
		AudioManager.play(&"ui_ok")
		Game.start_level(card.level_id)
	else:
		AudioManager.play(&"deny")


func back() -> void:
	AudioManager.play(&"ui_back")
	Game.goto_lobby()


func handle(act: StringName, device: int) -> void:
	# along the street, left and right follow level order
	var i := cards.find(focused() as UiLevelCard)
	if i >= 0 and (act == &"left" or act == &"right"):
		focus_item(cards[posmod(i + (1 if act == &"right" else -1), cards.size())])
	else:
		super.handle(act, device)
