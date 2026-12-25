class_name DishState extends RefCounted
## A vessel (or the rolling mat, vessel "roll") and what has been put in it.

var vessel: String
var parts: Array[String] = []
var dirty: bool = false
var wash_progress: float = 0.0
var drip_progress: float = 0.0


func _init(p_vessel: String = "bowl", p_dirty: bool = false) -> void:
	vessel = p_vessel
	dirty = p_dirty


func is_empty() -> bool:
	return parts.is_empty()


func key() -> String:
	return "%s|%s|%s" % [vessel, ",".join(parts), "dirty" if dirty else "clean"]
