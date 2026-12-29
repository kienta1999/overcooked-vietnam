class_name UiHud extends CanvasLayer
## In-level display. It only listens to the session and never changes the rules.

const MARGIN := Vector2(58, 34)  # 3 % safe area at 1920x1080
const TICKET_GAP := 12.0
const EVENT_KEYS := {&"leak": ["EVENT_LEAK_WARN", "EVENT_LEAK_ON"], &"blackout": ["EVENT_DARK_WARN", "EVENT_DARK_ON"],
		&"train": ["EVENT_TRAIN_WARN", "EVENT_TRAIN_ON"], &"scooter": ["EVENT_SCOOTER_WARN", "EVENT_SCOOTER_ON"],
		&"fire": ["EVENT_FIRE_ON", "EVENT_FIRE_ON"],
		&"slam": ["EVENT_SLAM_WARN", "EVENT_SLAM_WARN"], &"breath": ["EVENT_BREATH_WARN", "EVENT_BREATH_WARN"],
		&"angry": ["EVENT_ANGRY_ON", "EVENT_ANGRY_ON"], &"course": ["EVENT_COURSE_ON", "EVENT_COURSE_ON"]}
## How long a warning waits to be taken over; the breath has no event of its own, the fire does.
const WARNING_TIME := 3.0
const BREATH_TIME := 2.5
## The bar of a boss level, top right; no ticket rail of that level reaches it.
const BOSS_BAR := Vector2(562, 84)
## each banner is this tall plus the gap; a fire can run at once with two other events
const BANNER_STEP := 100.0
## The money plate and, beside it, the combo badge: together no wider than the old money plate, so
## nothing of the kitchen is newly covered.
const MONEY_PLATE := Rect2(0, 78, 226, 112)
const BADGE_PLATE := Rect2(232, 78, 100, 112)
const COMBO_MAX := 4
const LOST_TIME := 0.9
## The hint goes once the player has switched this often.
const SWITCHES_LEARNT := 2

var session: Node
var tickets: Dictionary = {}  # order uid -> UiTicket
var tutorial: UiTutorial
var countdown_number := -1
var warnings: Dictionary = {}  # event id -> {"active": bool, "time": float}
## What the badge shows: serves in order so far, and the factor (1 = hidden).
var combo := 0
var factor := 1
## Factor of a combo that just broke, while its badge falls off.
var lost_factor := 0
var lost_age := 0.0
var switch_hint: UiCanvas
## Only on a boss level, else null.
var boss_bar: UiCanvas
## Share of the bar that is filled; it runs after the dishes fed.
var boss_fill := 0.0

var _root: Control
var _rail: Control
var _money: UiCanvas
var _clock: UiCanvas
var _center: UiCanvas
var _banner: UiCanvas
## A boss level has room for one banner under the bar; the others stand under the tickets.
var _banner_more: UiCanvas
var _boss_fed := 0
var _boss_pop := 0.0
var _reconnect: UiCanvas
var _queue: Object
var _served_recipes: Array[String] = []
var _expired_recipes: Array[String] = []
var _shown_money := 0
var _money_pop := 0.0
var _floaters: Array[Dictionary] = []
## Tips of this frame: the factor is read once the queue has finished with the serve.
var _tips: Array[int] = []
var _combo_pop := 0.0
var _count_age := 99.0
var _time_low_played := false


func setup(p_session: Node) -> void:
	layer = 10
	session = p_session
	_root = Control.new()
	_root.theme = UiStyle.theme()
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	_rail = Control.new()
	_rail.position = MARGIN
	_rail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_rail)
	_money = _corner(_paint_money, Vector2(400, 190), Vector2(0, 1))
	_clock = _corner(_paint_clock, Vector2(280, 150), Vector2(1, 1))
	_banner = _corner(_paint_banner, Vector2(580, BANNER_STEP * 3), Vector2(1, 0))
	_center = UiCanvas.new(_paint_countdown, Rect2(), true)
	_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.add_child(_center)
	if _level_id() == "pho_sang":
		tutorial = UiTutorial.new(session)
		_root.add_child(tutorial)
		tutorial.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
		tutorial.offset_left = -490
		tutorial.offset_right = 490
		tutorial.offset_top = -104 - MARGIN.y
		tutorial.offset_bottom = -MARGIN.y
	switch_hint = UiCanvas.new(_paint_switch_hint, Rect2(), true)
	switch_hint.visible = false
	_root.add_child(switch_hint)
	switch_hint.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_reconnect = UiCanvas.new(_paint_reconnect, Rect2(), true)
	_reconnect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_reconnect.process_mode = Node.PROCESS_MODE_ALWAYS
	_reconnect.visible = false
	_root.add_child(_reconnect)
	_update_boss(0.0)
	_connect(&"countdown", _on_countdown)
	_connect(&"event_warning", _on_event_warning)
	_connect(&"event_changed", _on_event_changed)
	PlayerManager.slot_disconnected.connect(_on_disconnected)
	PlayerManager.slot_reconnected.connect(_on_reconnected)


func _connect(signal_name: StringName, callable: Callable) -> void:
	if session.has_signal(signal_name):
		session.connect(signal_name, callable)


func _ready() -> void:
	if not PlayerManager.disconnected_slots().is_empty():
		_on_disconnected(PlayerManager.disconnected_slots()[0])


func _corner(painter: Callable, box_size: Vector2, anchor: Vector2) -> UiCanvas:
	var c := UiCanvas.new(painter, Rect2(), true)
	_root.add_child(c)
	c.anchor_left = anchor.x
	c.anchor_right = anchor.x
	c.anchor_top = anchor.y
	c.anchor_bottom = anchor.y
	c.offset_left = MARGIN.x if anchor.x == 0 else -box_size.x - MARGIN.x
	c.offset_top = MARGIN.y if anchor.y == 0 else -box_size.y - MARGIN.y
	c.offset_right = c.offset_left + box_size.x
	c.offset_bottom = c.offset_top + box_size.y
	return c


func _level_id() -> String:
	var level: Variant = session.get("level")
	return str(level.get("id")) if level != null else Game.level_id


func _process(delta: float) -> void:
	if not is_instance_valid(session):
		return
	_count_age += delta
	_money_pop = maxf(_money_pop - delta * 3.0, 0.0)
	_update_tickets()
	_update_combo(delta)
	_update_money(delta)
	_update_switch_hint()
	_update_boss(delta)
	for id: Variant in warnings.keys():
		var entry: Dictionary = warnings[id]
		entry.time += delta
		if not entry.active and entry.time > (BREATH_TIME if id == &"breath" else WARNING_TIME):
			warnings.erase(id)
	var left := time_left()
	if left <= 30.0 and left > 0.0 and not _time_low_played:
		_time_low_played = true
		pass  # GameSession emits this sound
		AudioManager.set_music_urgent(true)


func time_left() -> float:
	var v: Variant = session.get("time_left")
	return float(v) if v != null else 0.0


func _update_tickets() -> void:
	var queue: Variant = session.get("queue")
	if queue == null:
		return
	if queue != _queue:
		_queue = queue
		if _queue.has_signal(&"order_served"):
			_queue.connect(&"order_served", _on_served)
		if _queue.has_signal(&"order_expired"):
			_queue.connect(&"order_expired", _on_expired)
	var seen := {}
	var next_x := 0.0
	for order: Variant in _queue.get("orders") as Array:
		var uid := int(order.get("uid"))
		seen[uid] = true
		var ticket: UiTicket = tickets.get(uid)
		if ticket == null:
			ticket = UiTicket.new(uid, str(order.get("recipe_id")), next_x)
			tickets[uid] = ticket
			_rail.add_child(ticket)
			pass  # GameSession emits this sound
		ticket.target_x = next_x
		ticket.first = next_x == 0.0
		ticket.ratio = float(order.get("time_left")) / maxf(float(order.get("time_total")), 0.01)
		next_x += ticket.size.x + TICKET_GAP
	_place_banner(MARGIN.x + next_x - TICKET_GAP)
	for uid: int in tickets.keys():
		if seen.has(uid):
			continue
		var ticket: UiTicket = tickets[uid]
		var happy := ticket.recipe_id in _served_recipes
		if not happy and ticket.recipe_id not in _expired_recipes:
			happy = ticket.ratio > 0.02
		if happy:
			_served_recipes.erase(ticket.recipe_id)
		else:
			_expired_recipes.erase(ticket.recipe_id)
			pass  # GameSession emits this sound
		ticket.leave(happy)
		tickets.erase(uid)


## The event banner sits top right and drops below the tickets when the rail reaches it.
func _place_banner(rail_end: float) -> void:
	var clear := rail_end <= _root.size.x - MARGIN.x - _banner.size.x
	var top := MARGIN.y if clear else MARGIN.y + UiTicket.H + 14.0
	if boss_bar != null:
		top = MARGIN.y + BOSS_BAR.y + 12.0
	var height := _banner.size.y
	_banner.offset_top = top
	_banner.offset_bottom = top + height


func _on_served(order: Object, price: int, tip: int) -> void:
	_served_recipes.append(str(order.get("recipe_id")))
	_floaters.append({"text": "+" + UiData.money(price), "age": 0.0, "color": UiStyle.PAPER})
	if tip > 0:
		_tips.append(tip)


func _on_expired(order: Object) -> void:
	_expired_recipes.append(str(order.get("recipe_id")))


func _update_money(delta: float) -> void:
	var score: Variant = session.get("score")
	var money := int(score.get("money")) if score != null else 0
	if money != _shown_money:
		if money < _shown_money:
			_floaters.append({"text": "-" + UiData.money(_shown_money - money), "age": 0.0, "color": Color("ff9c8a")})
		_shown_money = money
		_money_pop = 1.0
	for tip: int in _tips:
		var line := tr("HUD_TIP") % UiData.money(tip) if factor <= 1 else tr("HUD_TIP_X") % [factor, UiData.money(tip)]
		_floaters.append({"text": line, "age": 0.0, "color": UiStyle.MUSTARD, "lane": 1})
	_tips.clear()
	for f: Dictionary in _floaters:
		f.age += delta
	_floaters = _floaters.filter(func(f: Dictionary) -> bool: return f.age < 1.5)


## The queue counts the combo. A queue without one (an older session) shows no badge.
func _update_combo(delta: float) -> void:
	_combo_pop = maxf(_combo_pop - delta * 3.0, 0.0)
	if lost_factor > 0:
		lost_age += delta
		if lost_age > LOST_TIME:
			lost_factor = 0
	var queue: Variant = session.get("queue")
	if queue == null:
		return
	var value: Variant = queue.get("combo")
	var now := int(value) if value != null else 0
	var now_factor := 1
	if value != null:
		now_factor = int(queue.call("multiplier")) if (queue as Object).has_method("multiplier") \
			else clampi(now, 1, COMBO_MAX)
	if now_factor > factor:
		_combo_pop = 1.0
		lost_factor = 0
	elif now_factor <= 1 and factor > 1:
		lost_factor = factor
		lost_age = 0.0
	combo = now
	factor = now_factor


func _paint_money(c: UiCanvas) -> void:
	var plate := MONEY_PLATE
	UiStyle.plate(c, plate, UiStyle.JADE, UiStyle.CREAM, 40, false)
	var coin := Vector2(44, plate.get_center().y)
	c.draw_circle(coin, 28, UiStyle.MUSTARD, true, -1.0, true)
	c.draw_arc(coin, 28, 0, TAU, 40, UiStyle.INK, 5, true)
	c.draw_arc(coin, 19, 0, TAU, 32, Color("b9801c"), 4, true)
	c.draw_rect(Rect2(coin - Vector2(6, 6), Vector2(12, 12)), UiStyle.JADE_DARK)
	var size := int(60 * (1.0 + sin(_money_pop * PI) * 0.25))
	UiStyle.text(c, Vector2(142, plate.get_center().y), UiData.money(_shown_money), size, UiStyle.CREAM,
		UiStyle.title_font(), HORIZONTAL_ALIGNMENT_CENTER, 12, UiStyle.INK, 132)
	_paint_combo(c)
	for f: Dictionary in _floaters:
		if f.age < 0.0:
			continue
		var alpha := clampf((1.5 - f.age) * 2.0, 0.0, 1.0)
		UiStyle.text(c, Vector2(166, 30 + 46 * int(f.get("lane", 0)) - f.age * 60.0), f.text, 40, Color(f.color, alpha), UiStyle.title_font(),
			HORIZONTAL_ALIGNMENT_CENTER, 12, Color(UiStyle.INK, alpha))


## x2 mustard, x3 orange, x4 chili with rays and sparks; a broken one turns grey, cracks and drops.
func _paint_combo(c: UiCanvas) -> void:
	var centre := BADGE_PLATE.get_center()
	var half := BADGE_PLATE.size / 2.0
	if factor > 1:
		var beat := 1.0 + sin(c.time * 7.0) * 0.025 if factor >= COMBO_MAX else 1.0
		var grow := (1.0 + sin(_combo_pop * PI) * 0.3) * beat
		var tilt := sin(_combo_pop * PI * 3.0) * 0.1 * _combo_pop
		c.draw_set_transform(centre, tilt, Vector2.ONE * grow)
		var step := clampi(factor - 2, 0, 2)
		var fill: Color = [UiStyle.MUSTARD, Color("e8701c"), UiStyle.CHILI][step]
		var ink: Color = UiStyle.INK if step == 0 else UiStyle.CREAM
		var rim: Color = [UiStyle.CREAM, UiStyle.CREAM, UiStyle.MUSTARD][step]
		c.draw_style_box(UiStyle.box(fill, UiStyle.INK, 5, 30, 8), Rect2(-half, BADGE_PLATE.size))
		if step == 2:
			for i in 12:
				var a := TAU * i / 12.0 + c.time * 0.8
				c.draw_colored_polygon(PackedVector2Array([Vector2(0, -10),
					Vector2(0, -10) + Vector2.from_angle(a - 0.13) * 42.0,
					Vector2(0, -10) + Vector2.from_angle(a + 0.13) * 42.0]), Color(1.0, 0.82, 0.35, 0.55))
		var border := UiStyle.box(Color.TRANSPARENT, rim, 4, 23)
		border.draw_center = false
		c.draw_style_box(border, Rect2(-half, BADGE_PLATE.size).grow(-7))
		UiStyle.text(c, Vector2(0, -12), "x%d" % factor, 62, ink, UiStyle.title_font(), HORIZONTAL_ALIGNMENT_CENTER,
			10 if step > 0 else 0, UiStyle.INK)
		_paint_pips(c, combo)
		if step == 2:
			for i in 3:
				var a := c.time * 2.2 + TAU * i / 3.0
				var at := Vector2(cos(a) * (half.x + 4.0), sin(a) * (half.y + 2.0))
				var r := 9.0 + sin(c.time * 9.0 + i * 2.0) * 3.0
				c.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -r), at + Vector2(r * 0.3, -r * 0.3),
					at + Vector2(r, 0), at + Vector2(r * 0.3, r * 0.3), at + Vector2(0, r), at + Vector2(-r * 0.3, r * 0.3),
					at + Vector2(-r, 0), at + Vector2(-r * 0.3, -r * 0.3)]), Color("fff0a8"))
	elif lost_factor > 0:
		var t := lost_age / LOST_TIME
		var alpha := clampf((1.0 - t) * 2.5, 0.0, 1.0)
		# a short shake where it was, then the two halves part and fall
		var fall := maxf(t - 0.3, 0.0) / 0.7
		var shake := sin(lost_age * 70.0) * 5.0 * maxf(0.3 - t, 0.0) / 0.3
		var grey := Color(0.56, 0.53, 0.5, alpha)
		for side: int in [-1, 1]:
			var at := centre + Vector2(shake + side * fall * 34.0, fall * fall * 110.0)
			c.draw_set_transform(at, side * fall * 0.7, Vector2.ONE)
			var shape := PackedVector2Array([Vector2(0, -half.y), Vector2(side * (half.x - 20), -half.y),
				Vector2(side * half.x, -half.y + 20), Vector2(side * half.x, half.y - 20),
				Vector2(side * (half.x - 20), half.y), Vector2(0, half.y), Vector2(9, 24), Vector2(-9, 4),
				Vector2(8, -18), Vector2(-7, -36)])
			c.draw_colored_polygon(shape, grey)
			shape.append(shape[0])
			c.draw_polyline(shape, Color(UiStyle.INK, alpha), 4.0, true)
			UiStyle.text(c, Vector2(side * 22, -12), "x" if side < 0 else str(lost_factor), 56,
				Color(0.9, 0.87, 0.82, alpha), UiStyle.title_font())
	c.draw_set_transform(Vector2.ZERO)


func _paint_pips(c: UiCanvas, filled: int) -> void:
	for i in COMBO_MAX:
		var at := Vector2((i - (COMBO_MAX - 1) / 2.0) * 20.0, 33)
		c.draw_circle(at, 8.5, UiStyle.INK, true, -1.0, true)
		c.draw_circle(at, 5.5, Color("fff8e4") if i < filled else UiStyle.MUTED, true, -1.0, true)


func _duo() -> Object:
	var value: Variant = session.get("duo")
	return value as Object if value != null else null


## Bottom centre until the player has found the button. While the tutorial is up it sits on its
## right end instead: in the middle it would hide the bowls the tutorial asks for.
func _update_switch_hint() -> void:
	var duo := _duo()
	switch_hint.visible = duo != null and int(duo.get("switches")) < SWITCHES_LEARNT
	if not switch_hint.visible:
		return
	var width := _switch_hint_width()
	var lift := MARGIN.y
	var left := -width / 2.0
	if tutorial != null and tutorial.visible:
		lift += tutorial.size.y + 10.0
		left = tutorial.offset_right - width
	switch_hint.offset_left = left
	switch_hint.offset_right = left + width
	switch_hint.offset_top = -lift - 68.0
	switch_hint.offset_bottom = -lift


func _switch_device() -> int:
	var duo := _duo()
	var active: Variant = duo.get("active") if duo != null else null
	var slot: Variant = active.get("slot") if active != null else null
	if slot != null:
		return (slot as PlayerSlot).device
	return PlayerManager.slots[0].device if not PlayerManager.slots.is_empty() else PlayerManager.KEYBOARD


func _switch_hint_width() -> float:
	var text := UiStyle.heavy_font().get_string_size(tr("HUD_SWITCH"), HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
	return UiGlyph.width(PlayerManager.glyph_set(_switch_device()), "switch", 22.0) + text + 70.0


func _paint_switch_hint(c: UiCanvas) -> void:
	var set_name := PlayerManager.glyph_set(_switch_device())
	c.draw_style_box(UiStyle.box(UiStyle.CREAM, UiStyle.INK, 5, 30, 8), Rect2(Vector2.ZERO, c.size))
	var w := UiGlyph.width(set_name, "switch", 22.0)
	var y := c.size.y / 2.0
	var beat := 1.0 + pow(absf(sin(c.time * 3.0)), 8.0) * 0.12
	UiGlyph.draw(c, Vector2(28 + w / 2.0, y), 22.0 * beat, set_name, "switch")
	UiStyle.text(c, Vector2(42 + w, y), tr("HUD_SWITCH"), 30, UiStyle.INK, UiStyle.heavy_font(),
		HORIZONTAL_ALIGNMENT_LEFT)


func clock_text() -> String:
	var s := int(ceil(maxf(time_left(), 0.0)))
	return "%d:%02d" % [s / 60, s % 60]


func _paint_clock(c: UiCanvas) -> void:
	var low := time_left() <= 30.0
	var beat := pow(absf(sin(c.time * PI * 1.6)), 6.0) if low else 0.0
	var plate := Rect2(0, 30, 280, 112).grow(beat * 9.0)
	UiStyle.plate(c, plate, UiStyle.CHILI if low else UiStyle.INK.lightened(0.08), UiStyle.CREAM, 40, false)
	var dial := Vector2(plate.position.x + 56, plate.get_center().y)
	c.draw_circle(dial, 30, UiStyle.CREAM, true, -1.0, true)
	var level: Variant = session.get("level")
	var total := float(level.get("duration")) if level != null else 180.0
	var frac := clampf(time_left() / maxf(total, 1.0), 0.0, 1.0)
	if frac > 0.01:
		var wedge := PackedVector2Array([dial])
		for k in 33:
			wedge.append(dial + Vector2.from_angle(-PI / 2.0 + TAU * frac * k / 32.0) * 23)
		c.draw_colored_polygon(wedge, UiStyle.CHILI if low else UiStyle.JADE)
	UiStyle.text(c, Vector2(plate.get_center().x + 36, plate.get_center().y), clock_text(), 68 + int(beat * 8),
		UiStyle.CREAM, UiStyle.title_font(), HORIZONTAL_ALIGNMENT_CENTER, 10, UiStyle.INK)


func _on_event_warning(id: StringName) -> void:
	warnings[id] = {"active": false, "time": 0.0}
	if id == &"leak":  # GameSession already sounds the blackout warning
		AudioManager.play(&"thunder")


func _on_event_changed(id: StringName, active: bool) -> void:
	if active:
		if id == &"fire":
			warnings.erase(&"breath")
		warnings[id] = {"active": true, "time": 0.0}
	else:
		warnings.erase(id)


func _paint_banner(c: UiCanvas) -> void:
	_paint_banners(c, banner_order() if boss_bar == null else banner_order().slice(0, 1))


func _paint_banner_more(c: UiCanvas) -> void:
	_paint_banners(c, banner_order().slice(1))


func _paint_banners(c: UiCanvas, ids: Array) -> void:
	var y := 0.0
	for id: Variant in ids:
		var entry: Dictionary = warnings[id]
		var keys: Array = EVENT_KEYS.get(id, ["", ""])
		var rect := Rect2(0, y, 580, 84)
		if id == &"fire":
			_paint_fire_banner(c, rect, float(entry.time))
			y += BANNER_STEP
			continue
		var blink: bool = not entry.active and fmod(float(entry.time), 0.4) < 0.2
		UiStyle.plate(c, rect, UiStyle.CHILI if blink else UiStyle.MUSTARD, UiStyle.INK, 30, false)
		var at := Vector2(56, rect.get_center().y)
		c.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -28), at + Vector2(30, 24), at + Vector2(-30, 24)]),
			UiStyle.INK)
		UiStyle.text(c, at + Vector2(0, 7), "!", 32, UiStyle.MUSTARD, UiStyle.heavy_font())
		UiStyle.text(c, Vector2(322, rect.get_center().y), tr(keys[1 if entry.active else 0]), 32,
			UiStyle.CREAM if blink else UiStyle.INK, UiStyle.heavy_font(), HORIZONTAL_ALIGNMENT_CENTER, 0,
			UiStyle.INK, 460)
		y += BANNER_STEP


## What the boss wants and has had; null on every other level.
func boss_fight() -> Object:
	var boss: Variant = session.get("boss")
	if boss == null:
		return null
	var fight: Variant = (boss as Object).get("fight")
	return fight as Object if fight != null else null


func _update_boss(delta: float) -> void:
	var fight := boss_fight()
	if fight == null:
		return
	if boss_bar == null:
		boss_bar = _corner(_paint_boss, BOSS_BAR, Vector2(1, 0))
		_banner_more = _corner(_paint_banner_more, Vector2(580, BANNER_STEP * 3), Vector2(0, 0))
		_banner_more.offset_top = MARGIN.y + UiTicket.H + 14.0
		_banner_more.offset_bottom = _banner_more.offset_top + BANNER_STEP * 3
	var fed := int(fight.get("fed"))
	if fed > _boss_fed:
		_boss_pop = 1.0
	_boss_fed = fed
	_boss_pop = maxf(_boss_pop - delta * 3.0, 0.0)
	boss_fill = move_toward(boss_fill, _boss_share(fight, fed), delta * 0.5)
	# Once it is over nothing is coming any more, and the ogre is to be seen.
	if bool(fight.get("won")) or time_left() <= 0.0:
		warnings.clear()


func _boss_share(fight: Object, dishes: int) -> float:
	return clampf(float(dishes) / maxf(float(fight.get("need")), 1.0), 0.0, 1.0)


func boss_text() -> String:
	var fight := boss_fight()
	return "" if fight == null else "%d / %d" % [int(fight.get("fed")), int(fight.get("need"))]


## Where the courses change, as shares of the bar.
func boss_notches() -> Array[float]:
	var out: Array[float] = []
	var fight := boss_fight()
	if fight == null:
		return out
	var starts: Variant = fight.get("starts")
	if starts is Array:
		for at: Variant in starts as Array:
			if int(at) > 0 and int(at) < int(fight.get("need")):
				out.append(_boss_share(fight, int(at)))
	return out


func _paint_boss(c: UiCanvas) -> void:
	var fight := boss_fight()
	if fight == null:
		return
	var angry := warnings.has(&"angry")
	c.draw_style_box(UiStyle.box(Color("ffd9cc") if angry else UiStyle.CREAM, UiStyle.INK, 5, 34, 8),
		Rect2(Vector2.ZERO, BOSS_BAR))
	var bar := Rect2(108, 24, 300, 38)
	c.draw_style_box(UiStyle.box(Color("d8c8a6"), UiStyle.INK, 4, 14), bar)
	if boss_fill > 0.0:
		var fill := Rect2(bar.position, Vector2(bar.size.x * boss_fill, bar.size.y))
		c.draw_style_box(UiStyle.box(UiStyle.JADE if boss_fill >= 1.0 else Color("e8791f"), UiStyle.INK, 4, 14),
			Rect2(fill.position, Vector2(maxf(fill.size.x, 28.0), fill.size.y)))
		c.draw_line(fill.position + Vector2(12, 11), fill.position + Vector2(maxf(fill.size.x - 12.0, 16.0), 11),
			Color(1, 1, 1, 0.35), 6, true)
	for share: float in boss_notches():
		var x := bar.position.x + bar.size.x * share
		c.draw_line(Vector2(x, bar.position.y - 8), Vector2(x, bar.end.y + 8), UiStyle.INK, 8, true)
		c.draw_line(Vector2(x, bar.position.y - 5), Vector2(x, bar.end.y + 5), UiStyle.CREAM, 3, true)
	var size := int(44 * (1.0 + sin(_boss_pop * PI) * 0.2))
	UiStyle.text(c, Vector2(484, 42), boss_text(), size, UiStyle.INK, UiStyle.title_font(),
		HORIZONTAL_ALIGNMENT_CENTER, 0, UiStyle.INK, 126)
	var shake := Vector2(sin(c.time * 47.0) * 5.0, cos(c.time * 61.0) * 3.0) if angry else Vector2.ZERO
	UiOgre.face(c, Vector2(52, 46) + shake, 37.0 * (1.0 + sin(_boss_pop * PI) * 0.15),
		_boss_share(fight, int(fight.get("fed"))), angry, int(fight.get("course")))


## The events shown, top to bottom: a fire first, it is the one to act on.
func banner_order() -> Array:
	var ids: Array = warnings.keys()
	if ids.has(&"fire"):
		ids.erase(&"fire")
		ids.push_front(&"fire")
	return ids


## The person who has the extinguisher in hand, else null.
func fire_holder() -> PlayerSlot:
	var cooks: Variant = session.get(&"players")
	if cooks is Array:
		for p: Variant in cooks:
			if p is Player and (p as Player).held is Extinguisher and (p as Player).slot.device != -2 \
					and not (p as Player).input.parked:
				return (p as Player).slot
	return null


## Red for as long as anything burns, with a flame for a sign; it beats so it is not tuned out.
## Says to get the extinguisher, then which button sprays.
func _paint_fire_banner(c: UiCanvas, rect: Rect2, age: float) -> void:
	var beat := pow(absf(sin(age * PI * 1.5)), 6.0)
	var plate := rect.grow(beat * 4.0)
	UiStyle.plate(c, plate, UiStyle.CHILI, UiStyle.CREAM, 30, false)
	var at := Vector2(56, rect.get_center().y)
	c.draw_circle(at, 33.0 + beat * 2.0, UiStyle.CREAM, true, -1.0, true)
	var flame := PackedVector2Array([Vector2(1, -28), Vector2(9, -12), Vector2(14, -17), Vector2(22, 2),
		Vector2(19, 17), Vector2(9, 25), Vector2(-9, 25), Vector2(-19, 17), Vector2(-22, 3), Vector2(-14, -11),
		Vector2(-10, -1), Vector2(-6, -17)])
	var heart := PackedVector2Array([Vector2(1, -5), Vector2(10, 10), Vector2(7, 21), Vector2(0, 24),
		Vector2(-8, 20), Vector2(-10, 10), Vector2(-4, 3)])
	for pair: Array in [[flame, UiStyle.CHILI], [heart, UiStyle.MUSTARD]]:
		var points := PackedVector2Array()
		for p: Vector2 in pair[0]:
			points.append(at + p)
		c.draw_colored_polygon(points, pair[1])
		points.append(points[0])
		c.draw_polyline(points, pair[1], 2.0, true)
	var holder: PlayerSlot = fire_holder()
	var line := tr("EVENT_FIRE_ON" if holder == null else "EVENT_FIRE_SPRAY")
	if holder != null:
		UiGlyph.draw(c, Vector2(132, rect.get_center().y), 27.0, PlayerManager.glyph_set(holder.device), "interact")
	UiStyle.text(c, Vector2(322 if holder == null else 360, rect.get_center().y), line, 32, UiStyle.CREAM,
		UiStyle.heavy_font(), HORIZONTAL_ALIGNMENT_CENTER, 8, UiStyle.INK, 460 if holder == null else 390)


func _on_countdown(n: int) -> void:
	countdown_number = n
	_count_age = 0.0
	pass  # GameSession emits this sound


func _paint_countdown(c: UiCanvas) -> void:
	if countdown_number < 0 or (countdown_number == 0 and _count_age > 0.9) or _count_age > 1.3:
		return
	var center := c.size / 2.0
	var pop := 1.0 + 0.6 * pow(maxf(0.0, 1.0 - _count_age * 4.0), 2.0)
	var value := tr("HUD_GO") if countdown_number == 0 else str(countdown_number)
	var w := 620.0 if countdown_number == 0 else 300.0
	c.draw_set_transform(center, 0.0, Vector2.ONE * pop)
	UiStyle.plate(c, Rect2(-w / 2.0, -140, w, 280), UiStyle.CHILI if countdown_number > 0 else UiStyle.JADE,
		UiStyle.CREAM, 90)
	UiStyle.text(c, Vector2.ZERO, value, 200 if countdown_number > 0 else 130, UiStyle.CREAM,
		UiStyle.title_font(), HORIZONTAL_ALIGNMENT_CENTER, 24, UiStyle.INK, w - 60)
	c.draw_set_transform(Vector2.ZERO)


func _on_disconnected(_slot: PlayerSlot) -> void:
	_reconnect.visible = true
	get_tree().paused = true


func _on_reconnected(_slot: PlayerSlot) -> void:
	if PlayerManager.disconnected_slots().is_empty():
		_reconnect.visible = false
		# While loading, the game goes on by itself once the level is shown.
		if not is_instance_valid(Game.pause_menu) and not Game.busy:
			get_tree().paused = false


func is_waiting_for_pad() -> bool:
	return _reconnect.visible


func _paint_reconnect(c: UiCanvas) -> void:
	var lost := PlayerManager.disconnected_slots()
	if lost.is_empty():
		return
	c.draw_rect(Rect2(Vector2.ZERO, c.size), Color(0.18, 0.08, 0.06, 0.66))
	var center := c.size / 2.0
	var rect := Rect2(center - Vector2(520, 220), Vector2(1040, 440))
	UiStyle.plate(c, rect, UiStyle.CREAM, UiStyle.CHILI, 56)
	var slot := lost[0]
	UiStyle.player_symbol(c, center + Vector2(0, -130), 44, slot.index, UiStyle.PLAYER_COLORS[slot.index])
	UiStyle.text(c, center + Vector2(0, -30), tr("HUD_RECONNECT") % (slot.index + 1), 64, UiStyle.INK,
		UiStyle.title_font(), HORIZONTAL_ALIGNMENT_CENTER, 0, UiStyle.INK, 940)
	var pulse := 34 * (1.0 + sin(c.time * 4.0) * 0.08)
	UiGlyph.draw(c, center + Vector2(-50, 68), pulse, "ps", "accept")
	UiGlyph.draw(c, center + Vector2(50, 68), pulse, "xbox", "accept")
	UiStyle.text(c, center + Vector2(0, 148), tr("HUD_TAKEOVER"), 34, UiStyle.MUTED, null,
		HORIZONTAL_ALIGNMENT_CENTER, 0, UiStyle.INK, 940)
