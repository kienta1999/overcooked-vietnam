class_name Order extends RefCounted
## One ticket waiting at the pass.

var recipe_id: String
var time_left: float
var time_total: float
var uid: int
## Course of the boss level the ticket belongs to.
var course: int = 0


func _init(p_recipe: String = "", p_time: float = 0.0, p_uid: int = 0) -> void:
	recipe_id = p_recipe
	time_left = p_time
	time_total = p_time
	uid = p_uid


func ratio() -> float:
	return time_left / time_total if time_total > 0.0 else 0.0
