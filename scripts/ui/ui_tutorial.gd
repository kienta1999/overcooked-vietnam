class_name UiTutorial extends Control
## First-level hint bar. Teaches a plain pho first (noodles, boil, bowl, broth, serve), then
## chopping when the first beef order arrives, then scallion. Watches only; never blocks play.

const STEPS: Array[String] = ["TUT_NOODLE", "TUT_BOIL", "TUT_BOWL", "TUT_BROTH", "TUT_SERVE"]
const BUTTONS: Array[String] = ["accept", "accept", "accept", "accept", "accept"]
## ingredient taught later -> text, in teaching order
const LESSONS := {"thit_bo": "TUT_BEEF", "hanh": "TUT_SCALLION"}
const PRAISE := 4.0

var session: Node
## Index of the basic step being taught, -1 once the first bowl is served.
var step := 0
## Ingredient being taught now, or "".
var lesson := ""
var _done: Array[bool] = [false, false, false, false, false]
var _praise := PRAISE
var _chopped: Dictionary = {}
var _taught: Dictionary = {}


func _init(p_session: Node) -> void:
	session = p_session
	size = Vector2(980, 104)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	_observe()
	step = _done.find(false)
	if step < 0:
		_update_lesson(delta)
	visible = step >= 0 or not lesson.is_empty() or _praise > 0.0
	queue_redraw()


func _update_lesson(delta: float) -> void:
	_praise -= delta
	if not lesson.is_empty():
		if not _chopped.has(lesson):
			return
		_taught[lesson] = true
		lesson = ""
		_praise = PRAISE
	for id: String in LESSONS:
		if _taught.has(id):
			continue
		if _chopped.has(id):  # learnt without being told
			_taught[id] = true
		elif _ordered(id):
			lesson = id
			return
		else:
			return


## Whether an open order needs this ingredient.
func _ordered(id: String) -> bool:
	var queue: Variant = session.get("queue")
	if queue == null:
		return false
	for order: Variant in queue.get("orders") as Array:
		for part: String in UiData.ticket_parts(str(order.get("recipe_id"))):
			if part.get_slice(":", 0) == id:
				return true
	return false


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
			if item.get("vessel") == "bowl" and not item.get("dirty") and not (parts as Array).is_empty():
				_done[2] = true
			for part: String in parts as Array:
				_see(part)
		elif item.has_method("key"):
			_see(item.call("key"))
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
		_done[3] = true
	elif key.contains(":chopped"):
		_chopped[id] = true


func _draw() -> void:
	draw_style_box(UiStyle.box(UiStyle.CREAM, UiStyle.JADE_DARK, 6, 30, 10), Rect2(Vector2.ZERO, size))
	if step < 0 and lesson.is_empty():
		UiStyle.text(self, size / 2.0, tr("TUT_DONE"), 34, UiStyle.JADE_DARK, UiStyle.title_font(),
			HORIZONTAL_ALIGNMENT_CENTER, 0, UiStyle.INK, size.x - 60)
		return
	var teaching := step >= 0
	var middle := 44.0 if teaching else size.y / 2.0
	draw_circle(Vector2(56, middle), 32, UiStyle.JADE if teaching else UiStyle.CHILI, true, -1.0, true)
	UiStyle.text(self, Vector2(56, middle), str(step + 1) if teaching else "!", 40, UiStyle.CREAM, UiStyle.title_font())
	var device := -1
	if not PlayerManager.slots.is_empty():
		device = PlayerManager.slots[0].device
	UiGlyph.draw(self, Vector2(128, middle), 24, PlayerManager.glyph_set(device),
		BUTTONS[step] if teaching else "interact")
	UiStyle.text(self, Vector2(178, middle), tr(STEPS[step] if teaching else LESSONS[lesson]), 31, UiStyle.INK, null,
		HORIZONTAL_ALIGNMENT_LEFT, 0, UiStyle.INK, size.x - 200)
	if not teaching:
		return
	for i in STEPS.size():
		draw_circle(Vector2(size.x / 2.0 + (i - (STEPS.size() - 1) / 2.0) * 28, 86), 7,
			UiStyle.JADE if _done[i] else Color("d8c8a6"), true, -1.0, true)
