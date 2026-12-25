class_name ItemState extends RefCounted
## One loose ingredient (or a finished roll).

enum Heat { RAW, COOKED, BURNT }

const HEAT_NAMES: Array[String] = ["raw", "cooked", "burnt"]

var id: StringName
var chopped: bool = false
var heat: Heat = Heat.RAW
var chop_progress: float = 0.0
## Seconds spent cooking while raw, and seconds spent on the fire after being cooked.
var cook_elapsed: float = 0.0
var burn_elapsed: float = 0.0


func _init(p_id: StringName = &"", p_chopped: bool = false, p_heat: Heat = Heat.RAW) -> void:
	id = p_id
	chopped = p_chopped
	heat = p_heat


## Builds an item from a part key such as "thit_bo:chopped:raw" or "goi_cuon".
static func from_key(part_key: String) -> ItemState:
	var bits: PackedStringArray = part_key.split(":")
	if bits.size() < 3:
		return ItemState.new(StringName(part_key))
	return ItemState.new(StringName(bits[0]), bits[1] == "chopped", HEAT_NAMES.find(bits[2]) as Heat)


func is_stateless() -> bool:
	return not GameData.items().has(String(id))


func key() -> String:
	if is_stateless():
		return String(id)
	return "%s:%s:%s" % [id, "chopped" if chopped else "whole", HEAT_NAMES[heat]]
