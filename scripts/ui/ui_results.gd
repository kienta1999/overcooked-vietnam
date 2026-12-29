class_name UiResults extends UiScreen
## End of shift: numbers count up, stars pop one by one, then the choices.

const COUNT_TIME := 1.4
const STAR_GAP := 0.45
## Presses still coming from the kitchen must neither skip the stars nor leave this screen.
const QUIET_TIME := 1.0

var result: Dictionary = {}
var elapsed := 0.0
var quiet := QUIET_TIME
var retry_button: Button
var next_button: Button
var select_button: Button
var _stars_shown := 0
var _done := false


func build() -> void:
	var shade := ColorRect.new()
	shade.color = Color(0.18, 0.08, 0.06, 0.6)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	stage.add_child(UiCanvas.new(_paint, Rect2(Vector2.ZERO, STAGE), true))
	retry_button = button("RESULT_RETRY", Rect2(460, 890, 300, 84), Game.restart_level)
	next_button = button("RESULT_NEXT", Rect2(810, 890, 300, 84), _next)
	select_button = button("RESULT_SELECT", Rect2(1160, 890, 300, 84), Game.goto_level_select)
	for b: Button in [retry_button, next_button, select_button]:
		b.disabled = true
		b.modulate.a = 0.0


func _ready() -> void:
	items.clear()
	super._ready()


func next_level() -> String:
	var ids := LevelConfig.all_ids()
	var i := ids.find(str(result.get("level_id", "")))
	if i < 0 or i + 1 >= ids.size() or not SaveManager.is_unlocked(ids[i + 1]):
		return ""
	return ids[i + 1]


func is_done() -> bool:
	return _done


func _process(delta: float) -> void:
	quiet = maxf(quiet - delta, 0.0)
	if _done:
		return
	elapsed += delta
	var stars := int(result.get("stars", 0))
	while _stars_shown < stars and elapsed > COUNT_TIME + STAR_GAP * _stars_shown:
		_stars_shown += 1
		AudioManager.play(&"star")
	if elapsed > COUNT_TIME + STAR_GAP * stars + 0.2:
		_finish_animation()


func _finish_animation() -> void:
	_done = true
	_stars_shown = int(result.get("stars", 0))
	elapsed = maxf(elapsed, COUNT_TIME + STAR_GAP * 3 + 1.0)
	next_button.visible = not next_level().is_empty()
	retry_button.position.x = 460 if next_button.visible else 610
	select_button.position.x = 1160 if next_button.visible else 1010
	for b: Button in [retry_button, next_button, select_button]:
		b.disabled = false
		b.modulate.a = 1.0
	focus_item(next_button if next_button.visible else retry_button, true)


func handle(act: StringName, device: int) -> void:
	if quiet > 0.0:
		return
	if not _done:
		# first press only skips the animation
		if act == &"accept" or act == &"start":
			quiet = QUIET_TIME
			_finish_animation()
		return
	if act == &"start":
		act = &"accept"
	super.handle(act, device)


## "3 in order" beside the dishes served; nothing from a session that does not count them.
func in_order_text() -> String:
	return tr("RESULT_IN_ORDER") % int(result.in_order) if result.has("in_order") else ""


## How the feast went; empty on every other level.
func boss_result() -> Dictionary:
	return result.get("boss", {})


func title_key() -> String:
	if not boss_result().is_empty():
		return "RESULT_BOSS_WIN" if bool(boss_result().get("won", false)) else "RESULT_BOSS_LOSE"
	return "RESULT_WIN" if int(result.get("stars", 0)) > 0 else "RESULT_LOSE"


## What each star asks for: money, or on a boss level the time still on the clock.
func star_text(i: int) -> String:
	var boss := boss_result()
	var needs: Array = result.get("thresholds", [0, 0, 0]) if boss.is_empty() else boss.get("star_left", [0, 0, 0])
	var need := int(needs[i]) if i < needs.size() else 0
	return UiData.money(need) if boss.is_empty() else clock(need)


## Whole seconds, rounded down so that it never shows a star that was not reached.
static func clock(seconds: float) -> String:
	var s := int(maxf(seconds, 0.0))
	return "%d:%02d" % [s / 60, s % 60]


## The three lines under the stars, `f` of the way through counting up.
func rows(f: float) -> Array:
	var tips: Array = ["RESULT_TIPS", UiData.money(roundi(float(result.get("tips", 0)) * f)), UiStyle.JADE]
	var boss := boss_result()
	if not boss.is_empty():
		var fed := "%d / %d" % [roundi(float(boss.get("fed", 0)) * f), int(boss.get("need", 0))]
		return [["RESULT_FED", fed, UiStyle.JADE],
			["RESULT_LEFT", clock(float(boss.get("left", 0.0)) * f), UiStyle.JADE], tips]
	return [["RESULT_SERVED", str(roundi(float(result.get("served", 0)) * f)), UiStyle.JADE], tips,
		["RESULT_EXPIRED", str(roundi(float(result.get("expired", 0)) * f)), UiStyle.CHILI]]


func _next() -> void:
	Game.start_level(next_level())


func _paint(c: UiCanvas) -> void:
	UiStyle.plate(c, Rect2(400, 90, 1120, 910), UiStyle.CREAM, UiStyle.CHILI, 56)
	UiStyle.plate(c, Rect2(620, 36, 680, 130), UiStyle.CHILI, UiStyle.CREAM, 60, false)
	UiStyle.text(c, Vector2(960, 100), tr(title_key()), 68, UiStyle.CREAM,
		UiStyle.title_font(), HORIZONTAL_ALIGNMENT_CENTER, 0, UiStyle.INK, 610)
	UiStyle.text(c, Vector2(960, 196), tr(UiData.level_key(str(result.get("level_id", "")))), 40, UiStyle.JADE_DARK,
		UiStyle.title_font())
	for i in 3:
		var at := Vector2(960 + (i - 1) * 250, 356 - (24 if i == 1 else 0))
		var r := 92.0 if i == 1 else 78.0
		UiStyle.star(c, at, r, false)
		if i < _stars_shown:
			var age := elapsed - (COUNT_TIME + STAR_GAP * i)
			var pop := 1.0 + 0.5 * maxf(0.0, 1.0 - age * 4.0)
			UiStyle.star(c, at, r * pop, true)
		UiStyle.text(c, Vector2(at.x, 462), star_text(i), 30, UiStyle.MUTED, UiStyle.heavy_font())
	var f := clampf(elapsed / COUNT_TIME, 0.0, 1.0)
	f = 1.0 - pow(1.0 - f, 3.0)
	var y := 525.0
	for row: Array in rows(f):
		c.draw_style_box(UiStyle.box(UiStyle.PAPER, Color("cbb98f"), 2, 20), Rect2(520, y - 34, 880, 68))
		var label := UiStyle.text(c, Vector2(560, y), tr(row[0]), 34, UiStyle.INK, null, HORIZONTAL_ALIGNMENT_LEFT)
		if row[0] == "RESULT_SERVED" and not in_order_text().is_empty():
			UiStyle.text(c, Vector2(560 + label + 22, y + 2), in_order_text(), 26, UiStyle.MUTED, UiStyle.soft_font(),
				HORIZONTAL_ALIGNMENT_LEFT, 0, UiStyle.INK, 700 - label)
		UiStyle.text(c, Vector2(1360, y), row[1], 44, row[2], UiStyle.title_font(), HORIZONTAL_ALIGNMENT_RIGHT)
		y += 80.0
	UiStyle.plate(c, Rect2(520, 752, 880, 112), UiStyle.JADE, UiStyle.CREAM, 34, false)
	UiStyle.text(c, Vector2(560, 808), tr("RESULT_MONEY"), 44, UiStyle.CREAM, UiStyle.title_font(),
		HORIZONTAL_ALIGNMENT_LEFT)
	UiStyle.text(c, Vector2(1360, 808), UiData.money(roundi(float(result.get("money", 0)) * f)), 72,
		UiStyle.MUSTARD, UiStyle.title_font(), HORIZONTAL_ALIGNMENT_RIGHT, 10, UiStyle.INK)
