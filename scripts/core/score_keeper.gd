class_name ScoreKeeper extends RefCounted
## Money, counters and stars for one level run.

var money: int = 0
var served_count: int = 0
var expired_count: int = 0
var tip_total: int = 0
var thresholds: Array[int] = [0, 0, 0]


func setup(level: LevelConfig, player_count: int) -> void:
	money = 0
	served_count = 0
	expired_count = 0
	tip_total = 0
	thresholds = star_thresholds(level, player_count)


func add_sale(price: int, tip: int) -> void:
	money += price + tip
	tip_total += tip
	served_count += 1


func add_expired(price: int) -> void:
	expired_count += 1
	money = maxi(0, money - floori(price * GameData.num("expire_penalty")))


## Par is one order per interval, each worth the weighted average of what is open
## by the time it arrives (see `starts` in the level). `star_players` corrects it for the number
## of cooks: one cook gets new orders early whenever the queue is empty, four get in each other's way.
static func star_thresholds(level: LevelConfig, player_count: int) -> Array[int]:
	# A boss level gives stars for the seconds left, not for money.
	if not level.boss.is_empty():
		var left: Array[int] = []
		for t: Variant in level.boss.star_left[clampi(player_count, 1, 4) - 1]:
			left.append(int(t))
		return left
	var book := RecipeBook.load_default()
	var interval: float = OrderQueue.interval_for(level, player_count)
	var count: int = floori((level.duration - GameData.num("star_margin")) / interval + 0.000001)
	var par: float = 0.0
	for i: int in count:
		var at: float = GameData.num("first_order_at") + i * interval
		var weight_total: float = 0.0
		var price_total: float = 0.0
		for id: String in level.weights:
			if level.start_of(id) <= at + 0.000001:
				weight_total += float(level.weights[id])
				price_total += float(level.weights[id]) * book.price(id)
		par += price_total / weight_total
	par *= float(GameData.balance().star_players[clampi(player_count, 1, 4) - 1])
	var out: Array[int] = []
	for r: float in GameData.balance().star_ratio:
		out.append(roundi(par * r / 5.0 + 0.000001) * 5)
	return out


func stars() -> int:
	var n: int = 0
	for t: int in thresholds:
		if money >= t:
			n += 1
	return n
