class_name UiTutorial extends Control
## First-level hint bar. Watches what is held and what sits on stations; never blocks play.

const STEPS: Array[String] = ["TUT_NOODLE", "TUT_BOIL", "TUT_CHOP", "TUT_BOWL", "TUT_BROTH", "TUT_SERVE"]
const BUTTONS: Array[String] = ["accept", "accept", "interact", "accept", "accept", "accept"]

var session: Node
var step := 0
var _done: Array[bool] = [false, false, false, false, false, false]
var _finished := 0.0
var _chopped: Dictionary = {}


func _init(p_session: Node) -> void:
	session = p_session
	size = Vector2(980, 104)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	if _done[5]:
		_finished += delta
		visible = _finished < 4.0
	else:
		_observe()
	step = _done.find(false)
	queue_redraw()


func _observe() -> void:
	var items: Array = []
	for group: String in ["players", "stations"]:
		var list: Variant = session.get(group)
		if not list is Array:
			continue
		for node: Variant in list as Array:
			if is_instance_valid(node) and node.get("held") != null:
				items.append(node.get("held"))
	for item: Variant in items:
		var parts: Variant = item.get("parts")
		if parts is Array:  # a dish
			if item.get("vessel") == "bowl" and not item.get("dirty"):
				_done[3] = true
			for part: String in parts as Array:
				_see(part)
		elif item.has_method("key"):
			_see(item.call("key"))
	if _chopped.has("thit_bo") and _chopped.has("hanh"):
		_done[2] = true
	var score: Variant = session.get("score")
	if score != null and int(score.get("served_count")) > 0:
		_done.fill(true)


func _see(key: String) -> void:
	var id := key.get_slice(":", 0)
	if id == "banh_pho":
		_done[0] = true
		if key.ends_with(":cooked"):
			_done[1] = true
	elif key == "nuoc_pho":
		_done[4] = true
	elif key.contains(":chopped"):
		_chopped[id] = true


func _draw() -> void:
	draw_style_box(UiStyle.box(UiStyle.CREAM, UiStyle.JADE_DARK, 6, 30, 10), Rect2(Vector2.ZERO, size))
	if step < 0:
		UiStyle.text(self, size / 2.0, tr("TUT_DONE"), 34, UiStyle.JADE_DARK, UiStyle.title_font(),
			HORIZONTAL_ALIGNMENT_CENTER, 0, UiStyle.INK, size.x - 60)
		return
	draw_circle(Vector2(56, 44), 32, UiStyle.JADE, true, -1.0, true)
	UiStyle.text(self, Vector2(56, 44), str(step + 1), 40, UiStyle.CREAM, UiStyle.title_font())
	var device := -1
	if not PlayerManager.slots.is_empty():
		device = PlayerManager.slots[0].device
	UiGlyph.draw(self, Vector2(128, 44), 24, PlayerManager.glyph_set(device), BUTTONS[step])
	UiStyle.text(self, Vector2(178, 44), tr(STEPS[step]), 31, UiStyle.INK, null, HORIZONTAL_ALIGNMENT_LEFT, 0,
		UiStyle.INK, size.x - 200)
	for i in STEPS.size():
		draw_circle(Vector2(size.x / 2.0 + (i - 2.5) * 28, 86), 7,
			UiStyle.JADE if _done[i] else Color("d8c8a6"), true, -1.0, true)
